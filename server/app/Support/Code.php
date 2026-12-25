<?php

namespace App\Support;

/** Kódy, ktoré človek opisuje: tri štvorice bez zameniteľných znakov. */
final class Code
{
    private const ALPHABET = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

    public static function generate(): string
    {
        $code = '';
        for ($i = 0; $i < 12; $i++) {
            $code .= self::ALPHABET[random_int(0, strlen(self::ALPHABET) - 1)];
        }

        return self::normalize($code);
    }

    /** Na veľkosti písmen, medzerách a pomlčkách nezáleží. */
    public static function normalize(string $input): string
    {
        return implode('-', str_split(preg_replace('/[^A-Z0-9]/', '', strtoupper($input)), 4));
    }
}
