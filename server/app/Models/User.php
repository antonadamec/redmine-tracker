<?php

namespace App\Models;

use App\Enums\MembershipStatus;
use App\Enums\Role;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Hidden;
use Illuminate\Database\Eloquent\Casts\Attribute;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Foundation\Auth\User as Authenticatable;

/** Konto človeka. K údajom firmy sa dostane len cez členstvo v nej. */
#[Fillable(['name', 'email', 'password'])]
#[Hidden(['password', 'remember_token', 'two_factor_secret', 'recovery_codes'])]
class User extends Authenticatable
{
    /**
     * Firma, do ktorej pustilo firemné prihlásenie. Jeho poskytovateľa určuje
     * správca tej firmy, preto k iným firmám ani ku kontu nesmie dať prístup.
     * null = prihlásenie heslom, 0 = firma firemné prihlásenie zrušila.
     */
    public ?int $only = null;

    protected function casts(): array
    {
        return [
            'password' => 'hashed',
            'server_admin' => 'boolean',
            'two_factor_secret' => 'encrypted',
            'two_factor_confirmed_at' => 'datetime',
            'recovery_codes' => 'array',
        ];
    }

    protected function email(): Attribute
    {
        return Attribute::set(fn (string $value) => mb_strtolower(trim($value)));
    }

    public function memberships(): HasMany
    {
        return $this->hasMany(Membership::class)
            ->when($this->only !== null, fn ($query) => $query->where('company_id', $this->only));
    }

    public function identities(): HasMany
    {
        return $this->hasMany(Identity::class);
    }

    public function devices(): HasMany
    {
        return $this->hasMany(Device::class);
    }

    public function hasTwoFactor(): bool
    {
        return $this->two_factor_confirmed_at !== null;
    }

    public function administersServer(): bool
    {
        return $this->server_admin && $this->only === null;
    }

    public function administers(Company $company): bool
    {
        return $this->administeredCompanies()->contains($company);
    }

    /** @return Collection<int, Company> */
    public function administeredCompanies(): Collection
    {
        return Company::where('active', true)
            ->when($this->only !== null, fn ($query) => $query->whereKey($this->only))
            ->whereHas('memberships', fn ($query) => $query->where([
                'user_id' => $this->id,
                'role' => Role::Admin,
                'status' => MembershipStatus::Active,
            ]))
            ->orderBy('name')->get();
    }

    /**
     * Smie správca firmy obnoviť prihlásenie tohto konta? Len ak konto patrí
     * iba do nej, inak by sa ním dostal do cudzej firmy.
     */
    public function belongsOnlyTo(Company $company): bool
    {
        return ! $this->server_admin
            && Membership::where('user_id', $this->id)->where('company_id', '!=', $company->id)->doesntExist();
    }
}
