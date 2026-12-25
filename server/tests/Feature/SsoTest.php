<?php

namespace Tests\Feature;

use App\Enums\MembershipStatus;
use App\Enums\Role;
use App\Models\Company;
use App\Models\Device;
use App\Models\DeviceRequest;
use App\Models\Identity;
use App\Models\User;
use App\Support\Setting;
use Firebase\JWT\JWT;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class SsoTest extends TestCase
{
    // IP adresa, aby testy nepotrebovali DNS.
    private const ISSUER = 'https://93.184.215.14/realms/firma';

    private const TENANT = '11111111-2222-3333-4444-555555555555';

    private static ?string $key = null;

    private static array $jwks;

    private Company $company;

    /** Čo poskytovateľ vloží do najbližšieho tokenu. */
    private array $claims = [];

    private array $userinfo = [];

    private string $signingKey;

    protected function setUp(): void
    {
        parent::setUp();
        if (self::$key === null) {
            $pair = openssl_pkey_new(['private_key_bits' => 2048]);
            openssl_pkey_export($pair, self::$key);
            $rsa = openssl_pkey_get_details($pair)['rsa'];
            $encode = fn (string $value) => rtrim(strtr(base64_encode($value), '+/', '-_'), '=');
            self::$jwks = ['keys' => [['kty' => 'RSA', 'kid' => 'k1', 'use' => 'sig', 'n' => $encode($rsa['n']), 'e' => $encode($rsa['e'])]]];
        }
        $this->signingKey = self::$key;
        $this->company = $this->install();
        $this->fakeProviders();
    }

    private function fakeProviders(): void
    {
        $document = fn (string $issuer, string $base) => [
            'issuer' => $issuer,
            'authorization_endpoint' => "$base/auth",
            'token_endpoint' => "$base/token",
            'jwks_uri' => "$base/keys",
            'userinfo_endpoint' => "$base/userinfo",
        ];
        $microsoft = 'https://login.microsoftonline.com/'.self::TENANT.'/v2.0';
        Http::preventStrayRequests();
        Http::fake([
            '*/token' => fn () => Http::response(['access_token' => 'pristup', 'id_token' => JWT::encode($this->claims, $this->signingKey, 'RS256', 'k1')]),
            '*/keys' => fn () => Http::response(self::$jwks),
            '*/userinfo' => fn () => Http::response($this->userinfo),
            self::ISSUER.'/.well-known/*' => Http::response($document(self::ISSUER, self::ISSUER)),
            'https://10.0.0.5/.well-known/*' => Http::response($document('https://10.0.0.5', 'https://10.0.0.5')),
            'https://login.microsoftonline.com/priklad.sk/*' => Http::response($document($microsoft, $microsoft)),
            "$microsoft/.well-known/*" => Http::response($document($microsoft, $microsoft)),
            'https://accounts.google.com/.well-known/*' => Http::response($document('https://accounts.google.com', 'https://oauth2.googleapis.com')),
        ]);
    }

    private function enable(array $config = [], ?Company $company = null): void
    {
        $company ??= $this->company;
        $company->giveSlug();
        $company->forceFill(['sso' => $config + ['type' => 'custom', 'label' => 'Keycloak', 'issuer' => self::ISSUER,
            'client_id' => 'tracker', 'client_secret' => 'tajne', 'auto' => true]])->save();
    }

    /** Celé prihlásenie u poskytovateľa. $claims prepíše to, čo by poslal správny. */
    private function sso(array $claims = [], ?string $state = null)
    {
        $url = "/prihlasenie/firma/{$this->company->slug}";
        $response = $this->get($url)->assertRedirect();
        parse_str(parse_url($response->headers->get('Location'), PHP_URL_QUERY), $query);
        $this->claims = array_filter([...[
            'iss' => $this->company->sso['issuer'], 'aud' => 'tracker', 'sub' => 'Osoba-1',
            'email' => 'Eva@priklad.sk', 'name' => 'Eva Vzorová',
            'nonce' => $query['nonce'] ?? null, 'iat' => time(), 'exp' => time() + 300,
        ], ...$claims], fn ($value) => $value !== null);

        return $this->get("$url/navrat?".http_build_query(['code' => 'kod', 'state' => $state ?? $query['state']]));
    }

    private function forgetBrowser(): static
    {
        $this->flushSession();
        $this->app['auth']->forgetGuards();
        Auth::shouldUse('web');

        return $this;
    }

    private function api(string $method, string $path, string $token, array $data = [])
    {
        $this->app['auth']->forgetGuards();

        return $this->json($method, "/api/v1/$path", $data, ['Authorization' => "Bearer $token"]);
    }

    public function test_a_new_colleague_waits_for_the_admin_unless_let_in(): void
    {
        $this->enable(['auto' => false]);
        $this->sso()->assertRedirect('/');
        $user = User::where('email', 'eva@priklad.sk')->sole();
        $this->assertNull($user->password);
        $this->assertSame(MembershipStatus::Pending, $user->memberships()->sole()->status);
        $this->get('/firmy')->assertOk()->assertSee('Prvá')->assertSee(MembershipStatus::Pending->label());

        // Druhé prihlásenie nájde to isté konto, aj keby sa zmenil e-mail.
        $user->memberships()->sole()->update(['status' => MembershipStatus::Active]);
        $this->forgetBrowser()->sso(['email' => 'nova@priklad.sk'])->assertRedirect('/');
        $this->assertAuthenticatedAs($user);
        $this->assertSame(1, Identity::count());

        // Na veľkosti písmen v čísle konta záleží.
        $this->enable(['auto' => true]);
        $this->forgetBrowser()->sso(['sub' => 'osoba-1', 'email' => 'ina@priklad.sk']);
        $other = User::where('email', 'ina@priklad.sk')->sole();
        $this->assertSame(MembershipStatus::Active, $other->memberships()->sole()->status);
        $this->assertSame(Role::Employee, $other->memberships()->sole()->role);
    }

    public function test_company_login_opens_only_that_company(): void
    {
        $this->enable();
        $second = Company::found('Druhá', $this->serverAdmin);
        $this->actingAs($this->serverAdmin);
        $this->sso()->assertRedirect(route('sso.link'));
        $this->post('/konto/firemne')->assertSessionHas('status');

        $this->forgetBrowser()->sso()->assertRedirect('/');
        $this->assertAuthenticatedAs($this->serverAdmin);
        $this->get('/firmy')->assertSee('Prvá')->assertDontSee('Druhá');
        $this->get("/admin/firmy/{$this->company->id}/zamestnanci")->assertOk();
        $this->get("/admin/firmy/{$second->id}/zamestnanci")->assertForbidden();
        $this->get('/admin/server')->assertForbidden();
        $this->get('/konto')->assertOk()->assertDontSee('Dvojfázové overenie</h2>', false);
        $this->getJson('/api/v1/me')->assertJsonCount(1, 'companies');
        $this->getJson("/api/v1/companies/{$second->id}/entries")->assertForbidden();

        // Konto, iné firmy ani pozvánky sa odtiaľto meniť nedajú.
        $password = ['current_password' => self::PASSWORD, 'password' => 'nove-heslo-123', 'password_confirmation' => 'nove-heslo-123'];
        $key = ['key' => $second->key];
        foreach ([['put', '/konto', ['name' => 'X']], ['put', '/konto/heslo', $password], ['post', '/konto/overenie', $password],
            ['post', '/firmy', ['company' => 'Tretia']], ['post', '/firmy/pripojit', $key], ['post', '/pozvanka/x', []],
            ['get', '/konto/firemne', []]] as [$method, $url, $data]) {
            $this->call($method, $url, $data)->assertRedirect('/firmy')->assertSessionHasErrors('limit');
        }
        $this->assertSame(2, Company::count());

        // Prihlásenie heslom vidí znova všetko.
        $this->forgetBrowser()->post('/prihlasenie', ['email' => 'spravca@priklad.sk', 'password' => self::PASSWORD]);
        $this->get('/firmy')->assertSee('Prvá')->assertSee('Druhá');
        $this->get('/admin/server')->assertOk();
    }

    public function test_an_app_confirmed_with_company_login_keeps_its_limits(): void
    {
        $this->enable();
        $second = Company::found('Druhá', $this->serverAdmin);
        $full = Device::issue($this->serverAdmin, 'Iný PC');
        Identity::create(['company_id' => $this->company->id, 'user_id' => $this->serverAdmin->id,
            'subject_hash' => hash('sha256', self::ISSUER.'|Osoba-1'), 'email' => 'eva@priklad.sk']);
        [$connect, $secret] = DeviceRequest::start('PC');

        // Appka pošle človeka na potvrdenie, ten sa vráti po firemnom prihlásení.
        $this->get("/pripojit/{$connect->code}")->assertRedirect('/prihlasenie');
        $this->sso()->assertRedirect("/pripojit/{$connect->code}");
        $this->post("/pripojit/{$connect->code}")->assertRedirect('/firmy');
        $this->get('/konto')->assertSee('Zatiaľ žiadna')->assertDontSee('Iný PC');
        $token = $this->postJson('/api/v1/connect/token', ['secret' => $secret])->assertOk()->json('token');

        $this->api('GET', 'me', $token)->assertJsonCount(1, 'companies')->assertJsonPath('companies.0.id', $this->company->id);
        $this->api('GET', "companies/{$second->id}/entries", $token)->assertForbidden();
        $this->api('POST', 'companies/join', $token, ['key' => $second->key])->assertStatus(422);
        $this->api('GET', 'me', $full)->assertJsonCount(2, 'companies');

        // Vypnutie firemného prihlásenia odhlási appky aj prehliadače, ktoré ho použili.
        $this->forgetBrowser()->sso();
        $this->company->refresh();
        $browser = session()->all();
        $this->actingAs($this->serverAdmin)->delete("/admin/firmy/{$this->company->id}/prihlasenie")->assertSessionHas('status');
        $this->api('GET', 'me', $token)->assertUnauthorized();
        $this->api('GET', 'me', $full)->assertOk();
        $this->forgetBrowser()->withSession($browser)->get('/firmy')->assertDontSee('Prvá');
        $this->get("/prihlasenie/firma/{$this->company->slug}")->assertNotFound();
    }

    public function test_an_existing_account_is_linked_only_with_its_password(): void
    {
        $this->enable();
        $eva = $this->user('eva@priklad.sk');
        $other = Company::found('Evina', $eva);
        [$connect] = DeviceRequest::start('PC');
        $this->get("/pripojit/{$connect->code}");

        $this->sso()->assertRedirect('/prihlasenie')->assertSessionHas('status');
        $this->assertGuest();
        $this->assertSame(0, Identity::count());
        $this->post('/prihlasenie', ['email' => 'eva@priklad.sk', 'password' => self::PASSWORD])->assertRedirect('/konto/firemne');
        // Samotné prihlásenie nestačí, človek prepojenie potvrdí.
        $this->assertSame(0, Identity::count());
        $this->get('/konto/firemne')->assertOk()->assertSee('eva@priklad.sk')->assertSee('Prvá');
        $this->post('/konto/firemne')->assertRedirect("/pripojit/{$connect->code}");
        $this->assertSame($eva->id, Identity::sole()->user_id);
        $this->assertSame(2, $eva->memberships()->count());

        $this->sso()->assertRedirect('/firmy')->assertSessionHas('status');
        $this->actingAs($this->serverAdmin)->sso()->assertSessionHasErrors('limit');
        $this->forgetBrowser()->sso()->assertRedirect('/');
        $this->get('/firmy')->assertDontSee('Evina');

        $this->actingAs($this->serverAdmin)->delete('/konto/firemne/'.Identity::sole()->id)->assertNotFound();
        $this->actingAs($eva)->get('/konto')->assertSee('Prepojené firemné kontá');
        $this->delete('/konto/firemne/'.Identity::sole()->id);
        $this->assertSame(0, Identity::count());
        $this->post('/konto/firemne')->assertSessionHasErrors('limit');
        $this->assertTrue($eva->administers($other));
    }

    public function test_forged_or_foreign_answers_are_refused(): void
    {
        $this->enable();
        foreach ([['nonce' => 'iny'], ['nonce' => null], ['aud' => 'ina-aplikacia'], ['aud' => ['tracker', 'x'], 'azp' => 'x'],
            ['iss' => 'https://93.184.215.14/realms/ina'], ['exp' => time() - 3600], ['exp' => null], ['sub' => null],
            ['email_verified' => false], ['email' => null]] as $claims) {
            $this->forgetBrowser()->sso($claims)->assertRedirect('/prihlasenie')->assertSessionHasErrors('limit');
        }
        $this->forgetBrowser()->sso(state: 'podstrceny')->assertSessionHasErrors('limit');
        openssl_pkey_export(openssl_pkey_new(['private_key_bits' => 2048]), $this->signingKey);
        $this->forgetBrowser()->sso()->assertSessionHasErrors('limit');
        $this->assertGuest();
        $this->assertSame(1, User::count());

        // Odpoveď z jednej firmy sa nedá použiť v druhej.
        $this->signingKey = self::$key;
        $second = Company::found('Druhá', $this->serverAdmin);
        $this->enable(company: $second);
        $this->forgetBrowser()->get("/prihlasenie/firma/{$second->slug}");
        $state = session('sso.pending.state');
        $this->get("/prihlasenie/firma/{$this->company->slug}/navrat?code=kod&state=$state")->assertSessionHasErrors('limit');
        $this->assertGuest();
    }

    public function test_an_email_only_in_userinfo_must_belong_to_the_same_person(): void
    {
        $this->enable();
        $this->userinfo = ['sub' => 'iny', 'email' => 'iny@priklad.sk'];
        $this->sso(['email' => null])->assertSessionHasErrors('limit');
        $this->userinfo = ['sub' => 'Osoba-1', 'email' => 'eva@priklad.sk'];
        $this->forgetBrowser()->sso(['email' => null])->assertRedirect('/');
        $this->assertDatabaseHas('users', ['email' => 'eva@priklad.sk']);
    }

    public function test_google_accepts_only_the_company_domain(): void
    {
        $this->enable(['type' => 'google', 'issuer' => 'https://accounts.google.com', 'domains' => ['priklad.sk']]);
        $this->sso(['hd' => null])->assertSessionHasErrors('limit');
        $this->forgetBrowser()->sso(['hd' => 'cudzia.sk'])->assertSessionHasErrors('limit');
        $this->forgetBrowser()->sso(['iss' => 'accounts.google.com', 'hd' => 'priklad.sk', 'email_verified' => true])->assertRedirect('/');
        $this->assertAuthenticated();
    }

    public function test_microsoft_keeps_the_person_when_the_app_registration_changes(): void
    {
        $this->enable(['type' => 'microsoft', 'tenant' => 'priklad.sk', 'issuer' => 'https://login.microsoftonline.com/'.self::TENANT.'/v2.0']);
        $this->sso(['oid' => 'cislo', 'email' => null, 'preferred_username' => 'eva@priklad.sk'])->assertRedirect('/');
        $this->forgetBrowser()->sso(['oid' => 'cislo', 'sub' => 'ine'])->assertRedirect('/');
        $this->assertSame(1, Identity::count());
    }

    public function test_the_company_admin_sets_the_provider_up(): void
    {
        $url = "/admin/firmy/{$this->company->id}/prihlasenie";
        $this->actingAs($this->user('cudzi@priklad.sk'))->get($url)->assertForbidden();
        $admin = $this->user('sef@priklad.sk');
        $this->member($this->company, $admin, Role::Admin);
        $app = ['client_id' => 'tracker', 'client_secret' => 'velmi-tajne'];
        $this->actingAs($admin)->get($url)->assertOk()->assertSee('/prihlasenie/firma/prva/navrat');

        $microsoft = ['type' => 'microsoft', 'tenant' => 'priklad.sk'];
        $this->put($url, ['type' => 'ine'] + $app)->assertSessionHasErrors('type');
        $this->put($url, ['type' => 'microsoft', 'tenant' => 'common'] + $app)->assertSessionHasErrorsIn('microsoft', 'tenant');
        $this->put($url, $microsoft + ['client_id' => 'tracker'])->assertSessionHasErrorsIn('microsoft', 'client_secret');
        $this->put($url, $microsoft + $app)->assertSessionHasNoErrors();
        $this->assertSame('https://login.microsoftonline.com/'.self::TENANT.'/v2.0', $this->company->refresh()->sso['issuer']);
        $this->assertStringNotContainsString('velmi-tajne', DB::table('companies')->value('sso'));
        $this->get($url)->assertOk()->assertDontSee('velmi-tajne')->assertSee('Microsoft');

        // Uložený kľúč ostane, ale len pre tú istú aplikáciu.
        $this->put($url, $microsoft + ['client_id' => 'tracker', 'auto' => '1'])->assertSessionHasNoErrors();
        $this->assertSame(['velmi-tajne', true], [$this->company->refresh()->sso['client_secret'], $this->company->sso['auto']]);
        $custom = ['type' => 'custom', 'label' => 'Keycloak'];
        $this->put($url, $custom + ['issuer' => self::ISSUER, 'client_id' => 'tracker'])->assertSessionHasErrorsIn('custom', 'client_secret');
        $this->put($url, $custom + ['issuer' => self::ISSUER.'/.well-known/openid-configuration'] + $app)->assertSessionHasNoErrors();
        $this->put($url, $custom + ['issuer' => 'http://93.184.215.14'] + $app)->assertSessionHasErrorsIn('custom', 'issuer');
        $this->put($url, ['type' => 'google', 'domains' => 'zle'] + $app)->assertSessionHasErrorsIn('google', 'domains');
        $this->put($url, ['type' => 'google', 'domains' => 'Priklad.sk, firma.sk'] + $app)->assertSessionHasNoErrors();
        $this->assertSame(['priklad.sk', 'firma.sk'], $this->company->refresh()->sso['domains']);

        // Do vnútornej siete pustí len správca servera.
        $internal = $custom + ['issuer' => 'https://10.0.0.5'] + $app;
        $this->put($url, $internal)->assertSessionHasErrorsIn('custom', 'issuer');
        $this->assertSame([], Setting::internalAddresses());
        $this->actingAs($this->serverAdmin)->put($url, $internal)->assertSessionHasNoErrors();
        $this->assertSame(['https://10.0.0.5'], Setting::internalAddresses());
        $this->get('/admin/server')->assertSee('Keycloak');
    }

    public function test_the_login_page_offers_the_right_companies(): void
    {
        $this->enable();
        $this->get('/prihlasenie')->assertOk()->assertDontSee('pokračovať cez');
        $this->get('/prihlasenie?firma=PRVA')->assertSee('Prvá: pokračovať cez Keycloak');
        $this->get('/prihlasenie?firma=ina')->assertDontSee('pokračovať cez')->assertSee('sme nenašli');
        $this->sso()->assertCookie('firma', 'prva');
        $this->forgetBrowser()->withCookie('firma', 'prva')->get('/prihlasenie')->assertSee('pokračovať cez Keycloak');

        $this->actingAs($this->serverAdmin)->put('/admin/server', ['registration' => '1', 'login_company' => $this->company->id])->assertSessionHasNoErrors();
        $this->forgetBrowser()->withCookies(['firma' => ''])->get('/prihlasenie')->assertSee('pokračovať cez Keycloak');
        $this->company->forceFill(['active' => false])->save();
        $this->get('/prihlasenie')->assertDontSee('pokračovať cez');
        $this->get('/prihlasenie/firma/prva')->assertNotFound();
    }
}
