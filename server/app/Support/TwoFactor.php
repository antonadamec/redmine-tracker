<?php

namespace App\Support;

use App\Models\User;
use BaconQrCode\Renderer\Image\SvgImageBackEnd;
use BaconQrCode\Renderer\ImageRenderer;
use BaconQrCode\Renderer\RendererStyle\RendererStyle;
use BaconQrCode\Writer;
use Illuminate\Support\Facades\DB;
use PragmaRX\Google2FA\Google2FA;

/** Kódy z autentifikátora (TOTP): Microsoft, Google, 1Password a ďalšie. */
class TwoFactor
{
    private const RECOVERY_CODES = 8;

    public function __construct(private Google2FA $totp) {}

    /** Pripraví nové tajomstvo. Platiť začne až po potvrdení kódom. */
    public function prepare(User $user): void
    {
        $user->forceFill([
            'two_factor_secret' => $this->totp->generateSecretKey(32),
            'two_factor_confirmed_at' => null,
            'two_factor_window' => 0,
            'recovery_codes' => null,
        ])->save();
    }

    public function qrCode(User $user): string
    {
        $url = $this->totp->getQRCodeUrl(config('app.name'), $user->email, $user->two_factor_secret);
        $svg = (new Writer(new ImageRenderer(new RendererStyle(200, 2), new SvgImageBackEnd)))->writeString($url);

        return substr($svg, strpos($svg, '<svg'));
    }

    /** @return list<string>|null záložné kódy, ukážu sa len teraz */
    public function confirm(User $user, string $code): ?array
    {
        if ($user->two_factor_secret === null || ! $this->verifyTotp($user, $code)) {
            return null;
        }
        $codes = array_map(fn () => Code::generate(), range(1, self::RECOVERY_CODES));
        $user->forceFill([
            'two_factor_confirmed_at' => now(),
            'recovery_codes' => array_map($this->hash(...), $codes),
        ])->save();

        return $codes;
    }

    /** Kód z autentifikátora alebo záložný. Každý platí raz. */
    public function verify(User $user, string $code): bool
    {
        return $this->verifyTotp($user, $code) || $this->useRecoveryCode($user, $code);
    }

    public function disable(User $user): void
    {
        $user->forceFill([
            'two_factor_secret' => null,
            'two_factor_confirmed_at' => null,
            'two_factor_window' => 0,
            'recovery_codes' => null,
        ])->save();
    }

    private function verifyTotp(User $user, string $code): bool
    {
        $code = preg_replace('/\s/', '', $code);
        if (! preg_match('/^\d{6}$/', $code)) {
            return false;
        }
        $window = $this->totp->verifyKeyNewer($user->two_factor_secret, $code, $user->two_factor_window);

        return $window !== false
            && User::whereKey($user->id)->where('two_factor_window', '<', $window)
                ->update(['two_factor_window' => $window]) === 1;
    }

    private function useRecoveryCode(User $user, string $code): bool
    {
        return DB::transaction(function () use ($user, $code) {
            $locked = User::whereKey($user->id)->lockForUpdate()->first();
            $left = array_values(array_diff($locked->recovery_codes ?? [], [$this->hash(Code::normalize($code))]));
            if (count($left) === count($locked->recovery_codes ?? [])) {
                return false;
            }

            return $locked->forceFill(['recovery_codes' => $left])->save();
        });
    }

    /** Kódy sú náhodné a dlhé, pomalé hašovanie netreba. */
    private function hash(string $code): string
    {
        return hash('sha256', $code);
    }
}
