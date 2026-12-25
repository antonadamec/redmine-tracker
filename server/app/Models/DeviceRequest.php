<?php

namespace App\Models;

use App\Support\Code;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Str;

/**
 * Prihlásenie appky cez prehliadač. Appka dostane tajomstvo a adresu, človek
 * sa na nej prihlási ako vždy (aj s dvojfázovým overením) a appku potvrdí.
 * Heslo sa tak do appky nikdy nezadáva.
 */
#[Fillable(['name', 'code', 'secret_hash', 'expires_at'])]
class DeviceRequest extends Model
{
    public const MINUTES = 15;

    public $timestamps = false;

    protected function casts(): array
    {
        return ['expires_at' => 'datetime'];
    }

    /** @return array{self, string} žiadosť a tajomstvo, ktoré pozná len appka */
    public static function start(string $name): array
    {
        static::where('expires_at', '<', now())->delete();
        $secret = Str::random(64);

        return [static::create([
            'name' => $name,
            'code' => Code::generate(),
            'secret_hash' => hash('sha256', $secret),
            'expires_at' => now()->addMinutes(self::MINUTES),
        ]), $secret];
    }

    public static function waiting(string $code): ?self
    {
        return static::where('code', $code)->whereNull('user_id')
            ->where('expires_at', '>', now())->first();
    }

    public static function bySecret(string $secret): ?self
    {
        return static::where('secret_hash', hash('sha256', $secret))
            ->where('expires_at', '>', now())->first();
    }
}
