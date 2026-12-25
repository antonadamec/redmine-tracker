<?php

namespace Tests\Feature;

use App\Models\Company;
use App\Models\User;
use App\Support\Installation;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class InstallTest extends TestCase
{
    private const FORM = [
        'name' => 'Jana', 'email' => 'Jana@Priklad.sk', 'company' => 'Firma',
        'password' => self::PASSWORD, 'password_confirmation' => self::PASSWORD,
    ];

    public function test_everything_leads_to_the_wizard_until_installed(): void
    {
        foreach (['/', '/prihlasenie', '/registracia', '/admin'] as $url) {
            $this->get($url)->assertRedirect('/instalacia');
        }
        $this->get('/instalacia')->assertOk();
        $this->get('/up')->assertOk();
    }

    public function test_admin_form_needs_the_code(): void
    {
        $this->get('/instalacia/spravca')->assertRedirect('/instalacia');
        $this->post('/instalacia/spravca', self::FORM)->assertRedirect('/instalacia');
        $this->post('/instalacia', ['code' => 'AAAA-AAAA-AAAA'])->assertSessionHasErrors('code');
        $this->assertSame(0, User::count());
    }

    public function test_code_works_once_and_wizard_closes_for_good(): void
    {
        $installation = app(Installation::class);
        $code = $installation->code();
        $this->assertSame($code, $installation->code());

        // Na veľkosti písmen a pomlčkách nezáleží.
        $this->post('/instalacia', ['code' => strtolower(str_replace('-', ' ', $code))])
            ->assertRedirect('/instalacia/spravca');
        $this->assertFalse($installation->redeem($code));

        $this->post('/instalacia/spravca', ['password' => 'kratke'] + self::FORM)->assertSessionHasErrors('password');
        $company = $this->post('/instalacia/spravca', self::FORM) ? Company::sole() : null;
        $user = User::sole();
        $this->assertAuthenticatedAs($user);
        $this->assertSame('jana@priklad.sk', $user->email);
        $this->assertTrue($user->server_admin && $user->administers($company));

        // Ani prázdna databáza kont sprievodcu znova neotvorí.
        DB::table('memberships')->delete();
        DB::table('users')->delete();
        $this->app['auth']->forgetGuards();
        $this->flushSession();
        $this->get('/instalacia')->assertRedirect('/prihlasenie');
        $this->post('/instalacia', ['code' => $installation->code()])->assertRedirect('/prihlasenie');
        $this->post('/instalacia/spravca', self::FORM)->assertRedirect('/prihlasenie');
        $this->assertNull($installation->complete(self::FORM, false));
    }

    public function test_code_expires(): void
    {
        $installation = app(Installation::class);
        $code = $installation->code();
        $this->travel(Installation::CODE_HOURS + 1)->hours();
        $this->assertFalse($installation->redeem($code));
        $this->assertNotSame($code, $installation->code());
    }

    public function test_start_command_prints_the_code_only_before_installation(): void
    {
        $this->artisan('tracker:start')->expectsOutputToContain(app(Installation::class)->code())->assertSuccessful();
        $this->install();
        $this->artisan('tracker:start')->doesntExpectOutputToContain('Inštalačný kód')->assertSuccessful();
    }
}
