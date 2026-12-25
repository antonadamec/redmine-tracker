<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Str;

/** Prihlásená appka. Prihlásenie trvá, kým sa používa alebo ho človek nezruší. */
#[Fillable(['user_id', 'company_id', 'name', 'token_hash', 'last_used_at'])]
class Device extends Model
{
    public const UNUSED_DAYS = 180;

    protected function casts(): array
    {
        return ['last_used_at' => 'datetime'];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public static function issue(User $user, string $name, ?int $company = null): string
    {
        $token = Str::random(64);
        static::create([
            'user_id' => $user->id,
            'company_id' => $company,
            'name' => $name,
            'token_hash' => hash('sha256', $token),
            'last_used_at' => now(),
        ]);

        return $token;
    }

    /** Majiteľ s rovnakým rozsahom, s akým appku potvrdil. */
    public static function userByToken(?string $token): ?User
    {
        $device = self::byToken($token);
        $user = $device?->user;
        if ($user) {
            $user->only = $device->company_id;
        }

        return $user;
    }

    public static function byToken(?string $token): ?self
    {
        $device = $token === null ? null : static::with('user')
            ->where('token_hash', hash('sha256', $token))
            ->where('last_used_at', '>', now()->subDays(self::UNUSED_DAYS))
            ->first();
        if ($device?->last_used_at->lt(now()->subHour())) {
            $device->update(['last_used_at' => now()]);
        }

        return $device;
    }
}
