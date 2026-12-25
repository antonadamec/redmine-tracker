<?php

namespace Tests;

use App\Enums\MembershipStatus;
use App\Enums\Role;
use App\Models\Company;
use App\Models\Membership;
use App\Models\User;
use App\Support\Installation;
use Illuminate\Contracts\Auth\Authenticatable;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Foundation\Testing\TestCase as BaseTestCase;

abstract class TestCase extends BaseTestCase
{
    use RefreshDatabase;

    protected const PASSWORD = 'dlhe-heslo-1';

    protected User $serverAdmin;

    /** Nainštalovaný server s jednou firmou, registrácia je povolená. */
    protected function install(): Company
    {
        $this->serverAdmin = app(Installation::class)->complete([
            'name' => 'Správca', 'email' => 'spravca@priklad.sk',
            'password' => self::PASSWORD, 'company' => 'Prvá',
        ], registration: true);

        return Company::sole();
    }

    /** Iný človek = iný prehliadač. */
    public function actingAs(Authenticatable $user, $guard = null): static
    {
        $this->flushSession();

        return parent::actingAs($user, $guard);
    }

    protected function user(string $email): User
    {
        return User::create(['name' => $email, 'email' => $email, 'password' => self::PASSWORD]);
    }

    protected function member(
        Company $company,
        User $user,
        Role $role = Role::Employee,
        MembershipStatus $status = MembershipStatus::Active,
    ): Membership {
        return $company->memberships()->create(['user_id' => $user->id, 'role' => $role, 'status' => $status]);
    }
}
