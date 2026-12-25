<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

/**
 * Záznam času tak, ako ho posielajú zariadenia. Uzol je rovnaký ako vo
 * Firebase, `at` je tu poradie zápisu.
 */
class TimeEntry extends Model
{
    public $timestamps = false;

    protected $guarded = [];

    protected function casts(): array
    {
        return ['deleted' => 'boolean'];
    }

    public static function rules(string $prefix = ''): array
    {
        $alive = "exclude_if:{$prefix}deleted,true";

        return [
            "{$prefix}deleted" => ['boolean'],
            "{$prefix}changed" => ['required', 'integer', 'min:0'],
            "{$prefix}device.id" => ['required', 'string', 'max:64'],
            "{$prefix}device.name" => ['nullable', 'string', 'max:255'],
            "{$prefix}status" => [$alive, 'required', 'in:draft,sending,sent'],
            "{$prefix}issue.id" => [$alive, 'required', 'integer', 'min:0'],
            "{$prefix}issue.subject" => [$alive, 'nullable', 'string', 'max:1000'],
            "{$prefix}issue.project" => [$alive, 'nullable', 'string', 'max:255'],
            "{$prefix}activity.id" => [$alive, 'nullable', 'integer', 'min:0'],
            "{$prefix}activity.name" => [$alive, 'nullable', 'string', 'max:255'],
            "{$prefix}comment" => [$alive, 'nullable', 'string', 'max:10000'],
            "{$prefix}start" => [$alive, 'required', 'integer', 'min:0'],
            "{$prefix}end" => [$alive, 'nullable', 'integer', "gte:{$prefix}start"],
            "{$prefix}redmineId" => [$alive, 'nullable', 'integer', 'min:1'],
            "{$prefix}after" => [$alive, 'nullable', 'integer', 'min:0'],
            "{$prefix}sentAt" => [$alive, 'nullable', 'integer', 'min:0'],
        ];
    }

    /** Stĺpce z overeného uzla. */
    public static function columns(array $node): array
    {
        return [
            'deleted' => (bool) ($node['deleted'] ?? false),
            'status' => $node['status'] ?? 'draft',
            'issue_id' => $node['issue']['id'] ?? 0,
            'issue_subject' => $node['issue']['subject'] ?? null,
            'project' => $node['issue']['project'] ?? null,
            'activity_id' => $node['activity']['id'] ?? null,
            'activity_name' => $node['activity']['name'] ?? null,
            'comment' => $node['comment'] ?? null,
            'start_ms' => $node['start'] ?? null,
            'end_ms' => $node['end'] ?? null,
            'redmine_id' => $node['redmineId'] ?? null,
            'submit_after_id' => $node['after'] ?? null,
            'sent_ms' => $node['sentAt'] ?? null,
            'changed_ms' => $node['changed'],
            'device_id' => $node['device']['id'],
            'device_name' => $node['device']['name'] ?? null,
        ];
    }

    public function node(): array
    {
        $head = [
            'at' => $this->version,
            'changed' => $this->changed_ms,
            'device' => ['id' => $this->device_id, 'name' => $this->device_name ?? ''],
        ];
        if ($this->deleted) {
            return $head + ['deleted' => true];
        }

        return $head + array_filter([
            'status' => $this->status,
            'issue' => [
                'id' => $this->issue_id,
                'subject' => $this->issue_subject ?? '',
                'project' => $this->project ?? '',
            ],
            'activity' => $this->activity_id === null
                ? null : ['id' => $this->activity_id, 'name' => $this->activity_name ?? ''],
            'comment' => $this->comment ?? '',
            'start' => $this->start_ms,
            'end' => $this->end_ms,
            'redmineId' => $this->redmine_id,
            'after' => $this->submit_after_id,
            'sentAt' => $this->sent_ms,
        ], fn ($value) => $value !== null);
    }
}
