<?php

namespace App\Models;

use App\Enums\MembershipStatus;
use App\Enums\Role;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

/**
 * Pozvánka do firmy. Správca odovzdá odkaz človeku sám, server preto
 * nepotrebuje poštu. Do firmy sa dostane ten, kto odkaz má, nie ten, kto si
 * ako prvý zaregistroval pozvaný e-mail. V databáze je len odtlačok.
 */
#[Fillable(['email', 'role', 'token_hash', 'expires_at'])]
class Invitation extends Model
{
    public const DAYS = 7;

    protected function casts(): array
    {
        return ['role' => Role::class, 'expires_at' => 'datetime'];
    }

    public function company(): BelongsTo
    {
        return $this->belongsTo(Company::class);
    }

    /** Nová pozvánka na ten istý e-mail ruší predošlú. */
    public static function issue(Company $company, string $email, Role $role): string
    {
        $token = Str::random(48);
        $company->invitations()->updateOrCreate(['email' => $email], [
            'role' => $role,
            'token_hash' => hash('sha256', $token),
            'expires_at' => now()->addDays(self::DAYS),
        ]);

        return route('invitation', $token);
    }

    public static function valid(string $token): ?self
    {
        return static::with('company')
            ->where('token_hash', hash('sha256', $token))
            ->where('expires_at', '>', now())
            ->whereRelation('company', 'active', true)
            ->first();
    }

    /** Uspeje najviac raz. */
    public function accept(User $user): bool
    {
        return DB::transaction(function () use ($user) {
            if (static::where(['id' => $this->id, 'token_hash' => $this->token_hash])->delete() !== 1) {
                return false;
            }
            $membership = $this->company->memberships()->firstOrNew(['user_id' => $user->id]);
            // Pozvánka nemá správcovi firmy zobrať práva, ktoré už má.
            if (! $membership->exists || ! $membership->isAdmin()) {
                $membership->fill(['role' => $this->role, 'status' => MembershipStatus::Active])->save();
            }

            return true;
        });
    }
}
