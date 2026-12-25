<?php

namespace App\Support;

use App\Models\Membership;
use Firebase\JWT\JWT;
use Throwable;

/**
 * Oznamuje zariadeniam, že sa niečo zmenilo. Oznam nenesie žiadne údaje, len
 * ID zariadenia, ktoré zmenu urobilo. Firma môže namiesto spojenia so
 * serverom použiť vlastný Firebase.
 *
 * Oznam sa môže stratiť, zariadenia sa preto pýtajú aj samy.
 */
class Live
{
    private const ISSUER = 'https://tracker.invalid';

    private const RESOURCE = 'https://tracker.invalid/live';

    public function changed(Membership $membership, string $device): void
    {
        // Až po odpovedi, zápis na oznam nečaká a chyba oznamu ho nepokazí.
        defer(function () use ($membership, $device) {
            try {
                $firebase = Firebase::of($membership->company);
                if ($firebase) {
                    $firebase->signal($membership, $device);
                } elseif (function_exists('mercure_publish')) {
                    mercure_publish(self::topic($membership), json_encode(['by' => $device]), true);
                }
            } catch (Throwable $e) {
                report($e);
            }
        });
    }

    /** Ako sa má zariadenie pripojiť. Platí hodinu, potom si pýta znova. */
    public function access(Membership $membership): array
    {
        $firebase = Firebase::of($membership->company);
        if ($firebase) {
            return ['type' => 'firebase'] + $firebase->access($membership);
        }

        return [
            'type' => 'server',
            'path' => '/.well-known/mercure?match='.rawurlencode(self::topic($membership)),
            'token' => JWT::encode([
                'iss' => self::ISSUER,
                'aud' => self::RESOURCE,
                'exp' => now()->addHour()->timestamp,
                'authorization_details' => [[
                    'type' => 'https://mercure.rocks/authorization-detail',
                    'actions' => ['subscribe'],
                    'topics' => [['match' => self::topic($membership)]],
                ]],
            ], config('tracker.live_key'), 'HS256', null, ['typ' => 'at+jwt']),
        ];
    }

    private static function topic(Membership $membership): string
    {
        return "https://tracker.invalid/members/{$membership->id}";
    }
}
