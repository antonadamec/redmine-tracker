<?php

namespace App\Support;

use Illuminate\Support\Facades\DB;

/** Nastavenia celého servera, mení ich len jeho správca. */
final class Setting
{
    private const REGISTRATION = 'registration';

    private const INTERNAL = 'internal_redmines';

    /** Smie si novú firmu založiť ktokoľvek? */
    public static function registrationAllowed(): bool
    {
        return DB::table('settings')->where('name', self::REGISTRATION)->value('value') === '1';
    }

    public static function allowRegistration(bool $allowed): void
    {
        DB::table('settings')->upsert(['name' => self::REGISTRATION, 'value' => $allowed ? '1' : '0'], 'name');
    }

    /** @return list<string> adresy Redmine vo vnútornej sieti, ktoré sa smú volať */
    public static function internalRedmines(): array
    {
        return json_decode(DB::table('settings')->where('name', self::INTERNAL)->value('value') ?? '[]');
    }

    /** @param  list<string>  $origins */
    public static function allowInternalRedmines(array $origins): void
    {
        DB::table('settings')->upsert(['name' => self::INTERNAL, 'value' => json_encode(array_values(array_unique($origins)))], 'name');
    }
}
