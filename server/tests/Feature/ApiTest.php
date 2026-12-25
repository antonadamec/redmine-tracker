<?php

namespace Tests\Feature;

use App\Enums\MembershipStatus;
use App\Enums\Role;
use App\Models\Company;
use App\Models\Device;
use App\Models\DeviceRequest;
use App\Models\Membership;
use App\Models\User;
use App\Support\Setting;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class ApiTest extends TestCase
{
    private const UID = '0123456789abcdef0123456789abcdef';

    private Company $company;

    private User $employee;

    private Membership $membership;

    private string $token;

    protected function setUp(): void
    {
        parent::setUp();
        Http::preventStrayRequests();
        $this->company = $this->install();
        // IP adresa, aby testy nepotrebovali DNS.
        $this->company->update(['redmine_url' => 'https://93.184.215.14/redmine']);
        $this->employee = $this->user('zamestnanec@priklad.sk');
        $this->membership = $this->member($this->company, $this->employee);
        $this->token = Device::issue($this->employee, 'PC');
    }

    private function api(string $method, string $path, array $data = [], ?string $token = null, array $headers = [])
    {
        $this->app['auth']->forgetGuards();

        return $this->json($method, "/api/v1/$path", $data, $headers + ['Authorization' => 'Bearer '.($token ?? $this->token)]);
    }

    private function company(string $method, string $path, array $data = [], ?string $token = null, array $headers = [])
    {
        return $this->api($method, "companies/{$this->company->id}/$path", $data, $token, $headers);
    }

    private function asBrowser(User $user): static
    {
        $this->app['auth']->forgetGuards();
        Auth::shouldUse('web');

        return $this->actingAs($user);
    }

    private function node(array $extra = []): array
    {
        return [...[
            'changed' => 1_770_000_000_000,
            'device' => ['id' => 'pc', 'name' => 'PC'],
            'status' => 'draft',
            'issue' => ['id' => 7, 'subject' => 'Úloha', 'project' => 'Projekt'],
            'activity' => ['id' => 9, 'name' => 'Práca'],
            'comment' => '',
            'start' => 1_770_000_000_000,
        ], ...$extra];
    }

    public function test_an_app_signs_in_through_the_browser(): void
    {
        $start = $this->postJson('/api/v1/connect', ['device' => 'Notebook'])->assertOk();
        $poll = fn () => $this->postJson('/api/v1/connect/token', ['secret' => $start['secret']]);
        $poll()->assertStatus(202);

        Auth::shouldUse('web');
        $path = parse_url($start['url'], PHP_URL_PATH);
        $this->get($path)->assertRedirect('/prihlasenie');
        $this->asBrowser($this->employee)->get($path)->assertSee('Notebook')->assertSee($start['code']);
        $poll()->assertStatus(202);
        $this->asBrowser($this->employee)->post($path)->assertRedirect('/firmy');

        $token = $poll()->assertOk()['token'];
        $poll()->assertStatus(410);
        $this->assertDatabaseMissing('devices', ['token_hash' => $token]);
        $this->api('GET', 'me', token: $token)->assertOk()
            ->assertJsonPath('user.email', 'zamestnanec@priklad.sk')
            ->assertJsonPath('companies.0.name', 'Prvá')
            ->assertJsonPath('companies.0.redmineKey', false);

        $this->api('DELETE', 'device', token: $token)->assertNoContent();
        $this->api('GET', 'me', token: $token)->assertUnauthorized();
    }

    public function test_a_rejected_or_expired_request_gives_no_token(): void
    {
        [$rejected, $first] = DeviceRequest::start('A');
        $this->asBrowser($this->employee)->delete("/pripojit/{$rejected->code}");
        $this->postJson('/api/v1/connect/token', ['secret' => $first])->assertStatus(410);

        [$expired, $second] = DeviceRequest::start('B');
        $this->travel(DeviceRequest::MINUTES + 1)->minutes();
        $this->asBrowser($this->employee)->post("/pripojit/{$expired->code}")->assertRedirect("/pripojit/{$expired->code}");
        $this->postJson('/api/v1/connect/token', ['secret' => $second])->assertStatus(410);
    }

    public function test_devices_can_be_signed_out_and_a_new_password_signs_out_all(): void
    {
        $other = Device::issue($this->employee, 'Druhé PC');
        $device = Device::firstWhere('name', 'Druhé PC');
        $this->asBrowser($this->serverAdmin)->delete("/konto/zariadenia/{$device->id}")->assertNotFound();
        $this->asBrowser($this->employee)->get('/konto')->assertSee('Druhé PC');
        $this->delete("/konto/zariadenia/{$device->id}");
        $this->api('GET', 'me', token: $other)->assertUnauthorized();
        $this->api('GET', 'me')->assertOk();

        $this->asBrowser($this->employee)->put('/konto/heslo', ['current_password' => self::PASSWORD,
            'password' => 'ine-dlhe-heslo', 'password_confirmation' => 'ine-dlhe-heslo']);
        $this->api('GET', 'me')->assertUnauthorized();
    }

    public function test_entries_are_written_only_over_the_known_version(): void
    {
        $first = $this->company('PUT', 'entries/'.self::UID, $this->node(), headers: ['If-Match' => '0'])
            ->assertOk()->assertJsonPath('at', 1);
        $this->company('PUT', 'entries/'.self::UID, $this->node(), headers: ['If-Match' => '0'])->assertStatus(412);
        $this->company('PUT', 'entries/'.self::UID, $this->node())->assertStatus(428);
        $this->company('PUT', 'entries/'.self::UID, $this->node(['end' => 1_770_000_060_000, 'comment' => 'Hotovo']),
            headers: ['If-Match' => (string) $first['at']])->assertJsonPath('at', 2);
        $this->company('GET', 'entries/'.self::UID)->assertExactJson([
            'at' => 2, ...$this->node(['end' => 1_770_000_060_000, 'comment' => 'Hotovo']),
        ]);

        $deleted = ['changed' => 1_770_000_100_000, 'device' => ['id' => 'pc', 'name' => 'PC'], 'deleted' => true];
        $this->company('PUT', 'entries/'.self::UID, $deleted, headers: ['If-Match' => '2'])->assertOk();
        $this->company('GET', 'entries')->assertExactJson([self::UID => ['at' => 3, ...$deleted]]);
    }

    public function test_a_batch_and_changes_since(): void
    {
        $second = str_repeat('a', 32);
        $this->company('POST', 'entries', ['entries' => [self::UID => $this->node(), $second => $this->node()]])
            ->assertOk()->assertJsonPath("$second.at", 2);
        $this->assertSame([$second], array_keys($this->company('GET', 'entries?since=2')->json()));
        $this->assertSame('{}', $this->company('GET', 'entries?since=3')->content());
        $this->company('POST', 'entries', ['entries' => ['x' => $this->node()]])->assertUnprocessable();
        $this->company('POST', 'entries', ['entries' => [self::UID => $this->node(['status' => 'x'])]])->assertUnprocessable();
        $this->company('PUT', 'entries/'.self::UID, $this->node(['end' => 1]), headers: ['If-Match' => '1'])->assertUnprocessable();
    }

    public function test_companies_and_people_do_not_see_each_other(): void
    {
        $foreign = Company::found('Druhá', $this->serverAdmin);
        $this->company('POST', 'entries', ['entries' => [self::UID => $this->node()]]);
        $this->company('PATCH', 'settings', ['device' => 'pc', 'values' => ['pref-theme' => ['value' => 'dark']]]);

        $admin = Device::issue($this->serverAdmin, 'Správca');
        foreach (['entries', 'settings'] as $path) {
            $this->assertSame('{}', $this->company('GET', $path, token: $admin)->content());
            $this->api('GET', "companies/{$foreign->id}/$path")->assertForbidden();
        }
        $this->api('GET', "companies/{$foreign->id}/live")->assertForbidden();
        $this->api('POST', "companies/{$foreign->id}/entries", ['entries' => [self::UID => $this->node()]])->assertForbidden();

        // Rovnaký človek v druhej firme začína s prázdnymi údajmi.
        $this->member($foreign, $this->employee);
        $this->assertSame('{}', $this->api('GET', "companies/{$foreign->id}/entries")->content());
    }

    public function test_only_active_members_get_in(): void
    {
        foreach ([MembershipStatus::Pending, MembershipStatus::Suspended] as $status) {
            $this->membership->update(['status' => $status]);
            $this->company('GET', 'entries')->assertForbidden();
            $this->api('GET', 'me')->assertJsonPath('companies.0.active', false)->assertJsonPath('companies.0.redmineUrl', null);
        }
        $this->membership->update(['status' => MembershipStatus::Active]);
        $this->company->forceFill(['active' => false])->save();
        $this->company('GET', 'entries')->assertForbidden();
    }

    public function test_joining_with_a_key_from_the_app(): void
    {
        $token = Device::issue($this->user('novy@priklad.sk'), 'PC');
        $this->api('POST', 'companies/join', ['key' => 'ZLE'], $token)->assertUnprocessable()->assertJsonStructure(['message']);
        $this->api('POST', 'companies/join', ['key' => $this->company->key], $token)
            ->assertOk()->assertJsonPath('companies.0.pending', true);
        $this->company('GET', 'entries', token: $token)->assertForbidden();
    }

    public function test_settings_have_a_version_and_known_names(): void
    {
        $this->company('GET', 'settings/version')->assertExactJson(['version' => 0]);
        $this->company('PATCH', 'settings', ['device' => 'pc', 'values' => [
            'pref-theme' => ['changed' => 5, 'value' => 'dark'],
            'fund-2026-01-01' => ['changed' => 5, 'minutes' => 480],
        ]])->assertExactJson(['version' => 1]);
        $this->company('PATCH', 'settings', ['device' => 'pc', 'values' => ['pref-theme' => ['changed' => 6, 'value' => null]]]);
        $this->company('GET', 'settings')->assertExactJson([
            'pref-theme' => ['changed' => 6, 'value' => null],
            'fund-2026-01-01' => ['changed' => 5, 'minutes' => 480],
        ]);
        $this->company('GET', 'settings/version')->assertExactJson(['version' => 2]);
        $this->company('PATCH', 'settings', ['device' => 'pc', 'values' => ['redmineKey' => ['value' => 'x']]])->assertUnprocessable();
    }

    public function test_redmine_goes_through_the_server_with_the_members_own_key(): void
    {
        Http::fake([
            '*/users/current.json' => fn ($request) => $request->header('X-Redmine-API-Key') === ['dobry-kluc']
                ? Http::response(['user' => ['firstname' => 'Jana', 'lastname' => 'Nová', 'api_key' => 'dobry-kluc']])
                : Http::response('', 401),
            '*/time_entries.json' => Http::response(['time_entry' => ['id' => 5]], 201),
            '*/issues.json*' => Http::response(['issues' => []]),
        ]);
        $this->company('GET', 'redmine/issues.json')->assertStatus(409);
        $this->company('PUT', 'redmine-key', ['key' => 'zly'])->assertUnprocessable()->assertJsonPath('message', 'API kľúč nie je platný.');
        $this->company('PUT', 'redmine-key', ['key' => 'dobry-kluc'])->assertExactJson(['name' => 'Jana Nová']);
        $this->assertStringNotContainsString('dobry', DB::table('memberships')->where('id', $this->membership->id)->value('redmine_key'));
        $this->api('GET', 'me')->assertJsonPath('companies.0.redmineKey', true)->assertDontSee('dobry');

        $this->company('GET', 'redmine/issues.json?assigned_to_id=me&limit=100')->assertOk()->assertHeader('X-Redmine-Response', '1');
        Http::assertSent(fn ($request) => $request->url() === 'https://93.184.215.14/redmine/issues.json?assigned_to_id=me&limit=100');
        $this->company('POST', 'redmine/time_entries.json', ['time_entry' => ['issue_id' => 7]])->assertStatus(201);
        Http::assertSent(fn ($request) => $request->method() === 'POST' && $request['time_entry']['issue_id'] === 7
            && $request->header('X-Redmine-API-Key') === ['dobry-kluc']);

        $this->company('DELETE', 'redmine-key')->assertNoContent();
        $this->company('GET', 'redmine/issues.json')->assertStatus(409);
    }

    public function test_only_calls_the_apps_need_reach_redmine(): void
    {
        $this->membership->forceFill(['redmine_key' => 'kluc'])->save();
        foreach (['users.json', 'issues/7.json/../../users.json', 'my/account.json', 'issues.xml', 'issues.json%0a'] as $path) {
            $this->company('GET', "redmine/$path")->assertNotFound();
        }
        $this->company('POST', 'redmine/issues/7.json')->assertNotFound();
        Http::assertNothingSent();
    }

    public function test_internal_addresses_need_the_server_admin(): void
    {
        $owner = $this->user('majitel@priklad.sk');
        $company = Company::found('Druhá', $owner);
        $url = "/admin/firmy/{$company->id}/nastavenia";
        foreach (['http://127.0.0.1', 'http://10.1.2.3:3000/redmine', 'http://[::1]', 'http://169.254.169.254', 'http://2130706433'] as $address) {
            $this->asBrowser($owner)->put($url, ['company' => 'Druhá', 'redmine_url' => $address])->assertSessionHasErrors('redmine_url');
        }
        $this->put($url, ['company' => 'Druhá', 'redmine_url' => 'https://meno:heslo@93.184.215.14'])->assertSessionHasErrors('redmine_url');
        $this->asBrowser($owner)->put('/admin/server/redmine', ['internal' => 'http://10.1.2.3:3000'])->assertForbidden();

        // Aj keby sa adresa presmerovala do siete až neskôr, volanie sa zastaví.
        $company->update(['redmine_url' => 'http://10.1.2.3:3000/redmine']);
        $company->memberships()->sole()->forceFill(['redmine_key' => 'kluc'])->save();
        $token = Device::issue($owner, 'PC');
        $this->api('GET', "companies/{$company->id}/redmine/issues.json", token: $token)->assertStatus(502);
        Http::assertNothingSent();

        Http::fake(['http://10.1.2.3:3000/*' => Http::response(['issues' => []])]);
        $this->asBrowser($this->serverAdmin)->put('/admin/server/redmine', ['internal' => "http://10.1.2.3:3000/redmine\n"])->assertSessionHasNoErrors();
        $this->api('GET', "companies/{$company->id}/redmine/issues.json", token: $token)->assertOk();
    }

    public function test_the_server_admin_allows_an_internal_address_by_saving_it(): void
    {
        $this->asBrowser($this->serverAdmin)->put("/admin/firmy/{$this->company->id}/nastavenia",
            ['company' => 'Prvá', 'redmine_url' => 'http://10.0.0.5/redmine/'])->assertSessionHasNoErrors();
        $this->assertSame(['http://10.0.0.5'], Setting::internalAddresses());
        $this->assertSame('http://10.0.0.5/redmine', $this->company->fresh()->redmine_url);
    }

    public function test_keys_do_not_follow_a_changed_redmine_address(): void
    {
        $this->membership->forceFill(['redmine_key' => 'kluc'])->save();
        $save = fn (string $url) => $this->asBrowser($this->serverAdmin)
            ->put("/admin/firmy/{$this->company->id}/nastavenia", ['company' => 'Nový názov', 'redmine_url' => $url]);
        $save('https://93.184.215.14/redmine/');
        $this->assertSame('kluc', $this->membership->fresh()->redmine_key);
        $save('https://93.184.215.15');
        $this->assertNull($this->membership->fresh()->redmine_key);
    }

    public function test_live_access_covers_only_the_member(): void
    {
        $live = $this->company('GET', 'live')->assertOk()->assertJsonPath('type', 'server');
        $claims = json_decode(base64_decode(strtr(explode('.', $live['token'])[1], '-_', '+/')), true);
        $this->assertSame("https://tracker.invalid/members/{$this->membership->id}",
            $claims['authorization_details'][0]['topics'][0]['match']);
        $this->assertSame(['subscribe'], $claims['authorization_details'][0]['actions']);
    }

    public function test_firebase_carries_only_the_signal(): void
    {
        openssl_pkey_export(openssl_pkey_new(['private_key_bits' => 2048]), $private);
        $account = UploadedFile::fake()->createWithContent('ucet.json', json_encode([
            'client_email' => 'server@projekt.iam.gserviceaccount.com', 'private_key' => $private]));
        Http::fake([
            'https://oauth2.googleapis.com/token' => Http::response(['access_token' => 'pristup']),
            'https://projekt.firebaseio.com/*' => Http::response(['ok' => true]),
            'https://identitytoolkit.googleapis.com/*' => Http::response(['idToken' => 'x']),
        ]);
        $url = "/admin/firmy/{$this->company->id}/firebase";
        $form = ['url' => 'https://projekt.firebaseio.com/', 'api_key' => 'verejny-kluc', 'account' => $account];
        $this->asBrowser($this->serverAdmin)->put($url, ['url' => 'https://priklad.sk'] + $form)->assertSessionHasErrorsIn('firebase', 'url');
        $this->put($url, ['account' => UploadedFile::fake()->createWithContent('x.json', '{}')] + $form)->assertSessionHasErrorsIn('firebase', 'account');
        $this->put($url, $form)->assertSessionHasNoErrors();
        $this->assertStringNotContainsString('PRIVATE', DB::table('companies')->where('id', $this->company->id)->value('firebase'));
        $this->get("/admin/firmy/{$this->company->id}/nastavenia")->assertSee('https://projekt.firebaseio.com')->assertDontSee('PRIVATE');

        $this->company('GET', 'live')->assertJsonPath('type', 'firebase')->assertJsonPath('path', "users/tracker-{$this->membership->id}/signal")
            ->assertDontSee('PRIVATE');
        $this->company('POST', 'entries', ['entries' => [self::UID => $this->node(['comment' => 'Tajné'])]])->assertOk();
        Http::assertSent(fn ($request) => $request->url() === "https://projekt.firebaseio.com/users/tracker-{$this->membership->id}/signal.json"
            && $request->data() === ['by' => 'pc', 'at' => ['.sv' => 'timestamp']]);
        Http::assertNotSent(fn ($request) => str_contains($request->body(), 'Tajn'));

        $this->asBrowser($this->serverAdmin)->delete($url);
        $this->company('GET', 'live')->assertJsonPath('type', 'server');
    }

    public function test_the_tracker_page_and_its_session(): void
    {
        $dir = sys_get_temp_dir().'/tracker-'.uniqid();
        mkdir($dir);
        file_put_contents("$dir/index.html", '<head><base href="./"></head>');
        config(['tracker.web' => $dir]);
        $page = $this->asBrowser($this->employee)->get('/')->assertOk()->assertSee('<base href="/tracker/">', false);
        $this->assertStringContainsString('wasm-unsafe-eval', $page->headers->get('Content-Security-Policy'));
        // Tracker na webe používa prihlásenie z prehliadača.
        $this->getJson('/api/v1/me')->assertOk()->assertJsonPath('user.email', 'zamestnanec@priklad.sk');
        $this->asBrowser($this->user('bezfirmy@priklad.sk'))->get('/')->assertRedirect('/firmy');
        unlink("$dir/index.html");
        rmdir($dir);
    }

    public function test_the_api_has_no_administration(): void
    {
        $this->membership->update(['role' => Role::Admin]);
        $this->withHeaders(['Authorization' => "Bearer {$this->token}"])->get('/admin/firmy/'.$this->company->id.'/zamestnanci')
            ->assertRedirect('/prihlasenie');
    }
}
