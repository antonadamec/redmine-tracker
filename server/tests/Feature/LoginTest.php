<?php

namespace Tests\Feature;

use App\Models\PasswordLink;
use App\Models\User;
use App\Support\TwoFactor;
use Illuminate\Support\Facades\DB;
use PragmaRX\Google2FA\Google2FA;
use Tests\TestCase;

class LoginTest extends TestCase
{
    protected function setUp(): void
    {
        parent::setUp();
        $this->install();
    }

    private function login(string $password = self::PASSWORD)
    {
        return $this->post('/prihlasenie', ['email' => 'Spravca@priklad.sk', 'password' => $password]);
    }

    private function totp(User $user): string
    {
        return app(Google2FA::class)->getCurrentOtp($user->two_factor_secret);
    }

    /** @return list<string> záložné kódy */
    private function enableTwoFactor(User $user): array
    {
        $twoFactor = app(TwoFactor::class);
        $twoFactor->prepare($user);
        $codes = $twoFactor->confirm($user, $this->totp($user));
        // Práve použitý kód sa druhý raz neprijme, posunieme ho do minulosti.
        DB::table('users')->update(['two_factor_window' => 0]);

        return $codes;
    }

    public function test_login_and_logout(): void
    {
        $this->get('/')->assertRedirect('/prihlasenie');
        $this->login('zle-heslo-zle')->assertSessionHasErrors('email');
        $this->assertGuest();
        $this->login()->assertRedirect('/');
        $this->get('/firmy')->assertOk()->assertSee('Prvá');
        $this->post('/odhlasenie');
        $this->assertGuest();
    }

    public function test_attempts_are_limited(): void
    {
        for ($i = 0; $i < 5; $i++) {
            $this->login('zle-heslo-zle')->assertSessionHasErrors('email');
        }
        $this->login()->assertSessionHasErrors('limit');
        $this->assertGuest();
    }

    public function test_two_factor_setup_needs_password_and_a_valid_code(): void
    {
        $this->actingAs($this->serverAdmin);
        $this->post('/konto/overenie', ['current_password' => 'zle'])->assertSessionHasErrorsIn('twoFactor', 'current_password');
        $this->post('/konto/overenie', ['current_password' => self::PASSWORD]);
        $user = $this->serverAdmin->refresh();
        $this->assertFalse($user->hasTwoFactor());
        $this->assertStringNotContainsString($user->two_factor_secret, DB::table('users')->value('two_factor_secret'));
        $this->get('/konto')->assertSee('<svg', false);

        $this->put('/konto/overenie', ['code' => 'abcdef'])->assertSessionHasErrors('code');
        $this->put('/konto/overenie', ['code' => $this->totp($user)])->assertSessionHas('recovery_codes');
        $this->assertTrue($user->refresh()->hasTwoFactor());

        // Zapnuté overenie sa nedá vymeniť, len vypnúť heslom.
        $this->post('/konto/overenie', ['current_password' => self::PASSWORD])->assertStatus(409);
        $this->delete('/konto/overenie', ['current_password' => self::PASSWORD]);
        $this->assertFalse($user->refresh()->hasTwoFactor());
    }

    public function test_password_alone_is_not_enough_with_two_factor(): void
    {
        $this->enableTwoFactor($this->serverAdmin);
        $this->login()->assertRedirect('/prihlasenie/overenie');
        $this->assertGuest();
        $this->get('/')->assertRedirect('/prihlasenie');
        $this->post('/prihlasenie/overenie', ['code' => '12'])->assertSessionHasErrors('code');
        $this->assertGuest();

        $code = $this->totp($this->serverAdmin);
        $this->post('/prihlasenie/overenie', ['code' => $code])->assertRedirect('/');
        $this->assertAuthenticated();

        // Ten istý kód druhý raz neplatí.
        $this->post('/odhlasenie');
        $this->login();
        $this->post('/prihlasenie/overenie', ['code' => $code])->assertSessionHasErrors('code');
        $this->assertGuest();
    }

    public function test_recovery_code_works_once(): void
    {
        [$code] = $this->enableTwoFactor($this->serverAdmin);
        $this->login();
        $this->post('/prihlasenie/overenie', ['code' => strtolower($code)])->assertRedirect('/');
        $this->post('/odhlasenie');
        $this->login();
        $this->post('/prihlasenie/overenie', ['code' => $code])->assertSessionHasErrors('code');
        $this->assertGuest();
    }

    public function test_second_step_expires_and_is_limited(): void
    {
        $this->enableTwoFactor($this->serverAdmin);
        $this->login();
        for ($i = 0; $i < 5; $i++) {
            $this->post('/prihlasenie/overenie', ['code' => '12']);
        }
        $this->post('/prihlasenie/overenie', ['code' => $this->totp($this->serverAdmin)])->assertSessionHasErrors('limit');
        $this->travel(11)->minutes();
        $this->post('/prihlasenie/overenie', ['code' => $this->totp($this->serverAdmin)])->assertRedirect('/prihlasenie');
        $this->assertGuest();
    }

    public function test_password_link_works_once_and_keeps_two_factor(): void
    {
        $this->enableTwoFactor($this->serverAdmin);
        $url = PasswordLink::issue($this->serverAdmin);
        $this->get($url)->assertOk()->assertSee('spravca@priklad.sk');
        $new = ['password' => 'ine-dlhe-heslo', 'password_confirmation' => 'ine-dlhe-heslo'];
        $this->post($url, $new)->assertRedirect('/prihlasenie');
        $this->assertGuest();
        $this->get($url)->assertSee('Odkaz neplatí');
        $this->post($url, ['password' => 'tretie-heslo', 'password_confirmation' => 'tretie-heslo'])->assertRedirect($url);

        $this->login()->assertSessionHasErrors('email');
        $this->login('ine-dlhe-heslo')->assertRedirect('/prihlasenie/overenie');
    }

    public function test_changing_password_needs_the_old_one(): void
    {
        $this->actingAs($this->serverAdmin);
        $new = ['password' => 'ine-dlhe-heslo', 'password_confirmation' => 'ine-dlhe-heslo'];
        $this->put('/konto/heslo', ['current_password' => 'zle'] + $new)->assertSessionHasErrorsIn('password', 'current_password');
        $this->put('/konto/heslo', ['current_password' => self::PASSWORD] + $new)->assertSessionHasNoErrors();
        $this->get('/firmy')->assertOk();
        $this->post('/odhlasenie');
        $this->login('ine-dlhe-heslo')->assertRedirect('/');
    }

    public function test_console_can_rescue_an_account(): void
    {
        $this->enableTwoFactor($this->serverAdmin);
        $this->artisan('tracker:heslo', ['email' => 'spravca@priklad.sk', '--bez-2fa' => true])
            ->expectsOutputToContain('/heslo/')->assertSuccessful();
        $this->assertFalse($this->serverAdmin->refresh()->hasTwoFactor());
        $this->artisan('tracker:heslo', ['email' => 'nikto@priklad.sk'])->assertFailed();
    }
}
