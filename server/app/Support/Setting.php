<?php

namespace App\Support;

use Illuminate\Support\Facades\DB;

/** Nastavenia celého servera, mení ich len jeho správca. */
final class Setting
{
    private const REGISTRATION = 'registration';

    /** Smie si novú firmu založiť ktokoľvek? */
    public static function registrationAllowed(): bool
    {
        return DB::table('settings')->where('name', self::REGISTRATION)->value('value') === '1';
    }

    public static function allowRegistration(bool $allowed): void
    {
        DB::table('settings')->upsert(['name' => self::REGISTRATION, 'value' => $allowed ? '1' : '0'], 'name');
    }
}
