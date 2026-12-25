<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Str;

/**
 * Jednorazový odkaz na nastavenie hesla. Správca ho odovzdá človeku sám,
 * server preto nepotrebuje poštu. V databáze je len odtlačok.
 */
#[Fillable(['user_id', 'token_hash', 'expires_at'])]
class PasswordLink extends Model
{
    public const DAYS = 7;

    protected $primaryKey = 'user_id';

    public $incrementing = false;

    public $timestamps = false;

    protected function casts(): array
    {
        return ['expires_at' => 'datetime'];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    /** Nový odkaz ruší predošlý. */
    public static function issue(User $user): string
    {
        $token = Str::random(48);
        static::updateOrCreate(['user_id' => $user->id], [
            'token_hash' => hash('sha256', $token),
            'expires_at' => now()->addDays(self::DAYS),
        ]);

        return route('password.edit', $token);
    }

    public static function valid(string $token): ?self
    {
        return static::with('user')
            ->where('token_hash', hash('sha256', $token))
            ->where('expires_at', '>', now())
            ->first();
    }
}
