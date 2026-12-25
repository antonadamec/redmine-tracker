<?php

namespace App\Support;

use App\Models\Membership;
use App\Models\TimeEntry;
use Closure;
use Illuminate\Support\Facades\DB;

/**
 * Údaje jedného človeka v jednej firme. Každý zápis zamkne jeho členstvo
 * a dostane ďalšie poradové číslo, takže zariadenie, ktoré si pýta novinky od
 * posledného čísla, nemôže nič vynechať.
 */
class MemberStore
{
    public function __construct(private Live $live) {}

    /** @return array<string, array> */
    public function entries(Membership $membership, ?int $since): array
    {
        return TimeEntry::where('membership_id', $membership->id)
            ->when($since !== null, fn ($query) => $query->where('version', '>=', $since))
            ->orderBy('version')->get()
            ->mapWithKeys(fn (TimeEntry $entry) => [$entry->uid => $entry->node()])->all();
    }

    public function entry(Membership $membership, string $uid): ?TimeEntry
    {
        return TimeEntry::where(['membership_id' => $membership->id, 'uid' => $uid])->first();
    }

    /**
     * Zapíše záznamy. S $expected len vtedy, keď sa záznam od tejto verzie
     * nezmenil, inak vráti null.
     *
     * @param  array<string, array>  $nodes
     * @return array<string, array>|null
     */
    public function putEntries(Membership $membership, array $nodes, ?int $expected = null): ?array
    {
        $written = $this->locked($membership, function (Membership $locked) use ($nodes, $expected) {
            if ($expected !== null
                && ($this->entry($locked, (string) array_key_first($nodes))?->version ?? 0) !== $expected) {
                return null;
            }
            $rows = [];
            foreach ($nodes as $uid => $node) {
                $rows[] = [
                    'membership_id' => $locked->id,
                    'uid' => $uid,
                    'version' => ++$locked->entries_version,
                    ...TimeEntry::columns($node),
                ];
            }
            TimeEntry::upsert($rows, ['membership_id', 'uid']);
            $locked->save();

            return collect($rows)->mapWithKeys(fn (array $row) => [
                $row['uid'] => (new TimeEntry($row))->node(),
            ])->all();
        });
        if ($written) {
            $this->live->changed($membership, end($nodes)['device']['id']);
        }

        return $written;
    }

    /** @return array<string, array> */
    public function settings(Membership $membership): array
    {
        return DB::table('member_settings')->where('membership_id', $membership->id)
            ->pluck('value', 'name')->map(fn (string $value) => json_decode($value, true))->all();
    }

    /** @param  array<string, array>  $values */
    public function putSettings(Membership $membership, array $values, string $device): int
    {
        $version = $this->locked($membership, function (Membership $locked) use ($values) {
            DB::table('member_settings')->upsert(
                array_map(fn (string $name) => [
                    'membership_id' => $locked->id,
                    'name' => $name,
                    'value' => json_encode($values[$name], JSON_UNESCAPED_UNICODE),
                ], array_keys($values)),
                ['membership_id', 'name'],
            );
            $locked->settings_version++;
            $locked->save();

            return $locked->settings_version;
        });
        $this->live->changed($membership, $device);

        return $version;
    }

    private function locked(Membership $membership, Closure $write): mixed
    {
        return DB::transaction(fn () => $write(
            Membership::whereKey($membership->id)->lockForUpdate()->firstOrFail(),
        ), attempts: 3);
    }
}
