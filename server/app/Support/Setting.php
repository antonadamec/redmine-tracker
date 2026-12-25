<?php

namespace App\Support;

use Illuminate\Support\Facades\DB;

/** Nastavenia celého servera, mení ich len jeho správca. */
final class Setting
{
    private const REGISTRATION = 'registration';

    private const INTERNAL = 'internal_redmines';

    private const LOGIN_COMPANY = 'login_company';

    /** Smie si novú firmu založiť ktokoľvek? */
    public static function registrationAllowed(): bool
    {
        return DB::table('settings')->where('name', self::REGISTRATION)->value('value') === '1';
    }

    public static function allowRegistration(bool $allowed): void
    {
        DB::table('settings')->upsert(['name' => self::REGISTRATION, 'value' => $allowed ? '1' : '0'], 'name');
    }

    /** @return list<string> adresy vo vnútornej sieti, ktoré sa smú volať */
    public static function internalAddresses(): array
    {
        return json_decode(DB::table('settings')->where('name', self::INTERNAL)->value('value') ?? '[]');
    }

    /** @param  list<string>  $origins */
    public static function allowInternalAddresses(array $origins): void
    {
        DB::table('settings')->upsert(['name' => self::INTERNAL, 'value' => json_encode(array_values(array_unique($origins)))], 'name');
    }

    /** Firma, ktorej prihlásenie ponúkne prihlasovacia stránka každému. */
    public static function loginCompany(): ?int
    {
        return DB::table('settings')->where('name', self::LOGIN_COMPANY)->value('value');
    }

    public static function offerLogin(?int $company): void
    {
        DB::table('settings')->where('name', self::LOGIN_COMPANY)->delete();
        if ($company !== null) {
            DB::table('settings')->insert(['name' => self::LOGIN_COMPANY, 'value' => $company]);
        }
    }
}
