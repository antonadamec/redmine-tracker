<?php

namespace App\Models;

use App\Enums\MembershipStatus;
use App\Enums\Role;
use App\Support\Code;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Hidden;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Support\Facades\DB;

/**
 * Firma je izolované prostredie. Kľúčom sa k nej dá prihlásiť o členstvo,
 * prístup dá až správca firmy.
 */
#[Fillable(['name', 'redmine_url'])]
#[Hidden(['firebase'])]
class Company extends Model
{
    protected $attributes = ['active' => true];

    protected static function booted(): void
    {
        static::creating(fn (Company $company) => $company->key ??= Code::generate());
    }

    protected function casts(): array
    {
        return ['active' => 'boolean', 'firebase' => 'encrypted:array'];
    }

    public function memberships(): HasMany
    {
        return $this->hasMany(Membership::class);
    }

    public function invitations(): HasMany
    {
        return $this->hasMany(Invitation::class);
    }

    /** Založí firmu a zakladateľa spraví jej správcom. */
    public static function found(string $name, User $founder): self
    {
        return DB::transaction(function () use ($name, $founder) {
            $company = static::create(['name' => $name]);
            $company->memberships()->create([
                'user_id' => $founder->id,
                'role' => Role::Admin,
                'status' => MembershipStatus::Active,
            ]);

            return $company;
        });
    }

    public static function byKey(string $key): ?self
    {
        return static::where('key', Code::normalize($key))->where('active', true)->first();
    }
}
