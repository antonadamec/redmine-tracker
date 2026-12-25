<?php

namespace App\Support;

use App\Models\Company;
use App\Models\User;
use Illuminate\Contracts\Encryption\DecryptException;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Arr;
use Illuminate\Support\Facades\Crypt;
use Illuminate\Support\Facades\DB;

/**
 * Prvotné nastavenie servera. Kto pozná kód z konzoly, založí prvého správcu.
 * Potom sa už sprievodca otvoriť nedá, ani keby v databáze nebolo žiadne konto.
 */
class Installation
{
    private const DONE = 'installed_at';

    private const CODE = 'install_code';

    public const CODE_HOURS = 24;

    public function installed(): bool
    {
        return DB::table('settings')->where('name', self::DONE)->exists();
    }

    /** Platný kód, prípadne nový. Viac kópií servera tak vypíše ten istý. */
    public function code(): string
    {
        [$code] = $this->current();
        if ($code !== null) {
            return $code;
        }

        $code = Code::generate();
        DB::table('settings')->upsert([
            'name' => self::CODE,
            'value' => Crypt::encryptString(json_encode([
                'code' => $code,
                'expires' => now()->addHours(self::CODE_HOURS)->timestamp,
            ])),
        ], 'name');

        return $code;
    }

    /** Overí kód a zároveň ho zneplatní. Uspeje najviac raz. */
    public function redeem(string $input): bool
    {
        [$code, $stored] = $this->current();

        return $code !== null
            && hash_equals($code, Code::normalize($input))
            && DB::table('settings')->where(['name' => self::CODE, 'value' => $stored])->delete() === 1;
    }

    /**
     * Založí správcu servera a jeho firmu. Vráti null, ak to medzitým stihol
     * niekto iný.
     *
     * @param  array{company: string, name: string, email: string, password: string}  $data
     */
    public function complete(array $data, bool $registration): ?User
    {
        try {
            return DB::transaction(function () use ($data, $registration) {
                // Primárny kľúč nepustí druhú inštaláciu ani pri súbehu.
                DB::table('settings')->insert(['name' => self::DONE, 'value' => now()->toIso8601String()]);
                DB::table('settings')->where('name', self::CODE)->delete();

                Setting::allowRegistration($registration);

                $user = User::create(Arr::only($data, ['name', 'email', 'password']));
                $user->forceFill(['server_admin' => true])->save();
                Company::found($data['company'], $user);

                return $user;
            });
        } catch (UniqueConstraintViolationException) {
            return null;
        }
    }

    /** @return array{?string, ?string} kód a jeho uložená podoba */
    private function current(): array
    {
        $stored = DB::table('settings')->where('name', self::CODE)->value('value');
        if ($stored === null) {
            return [null, null];
        }
        try {
            $data = json_decode(Crypt::decryptString($stored), true);
        } catch (DecryptException) {
            return [null, null]; // Zmenil sa kľúč servera.
        }

        return $data['expires'] > now()->timestamp ? [$data['code'], $stored] : [null, null];
    }
}
