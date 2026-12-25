<?php

namespace Tests\Feature;

use App\Enums\MembershipStatus;
use App\Enums\Role;
use App\Models\Company;
use App\Models\Invitation;
use App\Models\PasswordLink;
use App\Models\User;
use App\Support\Setting;
use Tests\TestCase;

class CompanyTest extends TestCase
{
    private Company $first;

    private Company $second;

    private User $owner;

    protected function setUp(): void
    {
        parent::setUp();
        $this->first = $this->install();
        $this->owner = $this->user('majitel@priklad.sk');
        $this->second = Company::found('Druhá', $this->owner);
    }

    private function form(string $email, array $extra = []): array
    {
        return ['name' => 'Peter', 'email' => $email,
            'password' => self::PASSWORD, 'password_confirmation' => self::PASSWORD, ...$extra];
    }

    private function asGuest(): void
    {
        $this->app['auth']->forgetGuards();
        $this->flushSession();
    }

    public function test_registration_creates_an_isolated_company(): void
    {
        $this->post('/registracia', $this->form('peter@priklad.sk', ['company' => 'Tretia']));
        $company = Company::firstWhere('name', 'Tretia');
        $user = User::firstWhere('email', 'peter@priklad.sk');
        $this->assertAuthenticatedAs($user);
        $this->assertFalse($user->server_admin);
        $this->get("/admin/firmy/{$company->id}/zamestnanci")->assertOk()->assertDontSee('majitel@priklad.sk');
        foreach ([$this->first, $this->second] as $foreign) {
            $this->get("/admin/firmy/{$foreign->id}/zamestnanci")->assertForbidden();
            $this->put("/admin/firmy/{$foreign->id}/nastavenia", ['company' => 'X'])->assertForbidden();
        }
        $this->get('/admin/server')->assertForbidden();
    }

    public function test_registration_can_be_turned_off_but_the_key_still_works(): void
    {
        $this->actingAs($this->serverAdmin)->put('/admin/server', []);
        $this->assertFalse(Setting::registrationAllowed());
        $this->actingAs($this->owner)->post('/firmy', ['company' => 'Tretia'])->assertForbidden();
        $this->asGuest();
        $this->post('/registracia', $this->form('peter@priklad.sk', ['company' => 'Tretia']))->assertForbidden();
        $this->post('/registracia', $this->form('peter@priklad.sk', ['mode' => 'join', 'key' => $this->second->key]))
            ->assertRedirect('/firmy');
        $this->assertSame(2, Company::count());
    }

    public function test_company_key_only_requests_access(): void
    {
        $user = $this->user('peter@priklad.sk');
        $this->actingAs($user);
        $this->post('/firmy/pripojit', ['key' => 'AAAA-AAAA-AAAA'])->assertSessionHasErrors('key');
        $this->post('/firmy/pripojit', ['key' => strtolower($this->second->key)])->assertRedirect('/firmy');
        $membership = $user->memberships()->sole();
        $this->assertSame(MembershipStatus::Pending, $membership->status);
        $this->assertSame(Role::Employee, $membership->role);
        $this->get('/firmy')->assertSee('Čaká na schválenie');

        $url = "/admin/firmy/{$this->second->id}/zamestnanci/{$membership->id}";
        $this->put($url, ['role' => 'admin', 'active' => 1])->assertForbidden();
        $this->actingAs($this->owner)->put($url, ['role' => 'employee', 'active' => 1])->assertRedirect();
        $this->assertTrue($membership->refresh()->active());
        // Žiadosť sa dá zamietnuť, člen už nie.
        $this->delete($url)->assertStatus(409);

        // Opakované zadanie kľúča odobratý prístup nevráti.
        $this->put($url, ['role' => 'employee'])->assertRedirect();
        $this->actingAs($user)->post('/firmy/pripojit', ['key' => $this->second->key]);
        $this->assertSame(MembershipStatus::Suspended, $membership->refresh()->status);
    }

    public function test_old_key_stops_working(): void
    {
        $old = $this->second->key;
        $this->actingAs($this->owner)->post("/admin/firmy/{$this->second->id}/kluc");
        $this->assertNull(Company::byKey($old));
        $this->assertNotNull(Company::byKey($this->second->refresh()->key));
    }

    public function test_invitation_lets_in_whoever_has_the_link_once(): void
    {
        $this->actingAs($this->owner)
            ->post("/admin/firmy/{$this->second->id}/pozvanky", ['email' => 'Peter@priklad.sk', 'role' => 'employee']);
        $url = session('link');
        $this->asGuest();

        // Zaregistrovaný e-mail pozvaného bez odkazu nestačí.
        $squatter = $this->user('peter@priklad.sk');
        $this->assertSame(0, $squatter->memberships()->count());

        $this->get($url)->assertOk()->assertSee('Druhá');
        $this->post($url, $this->form('peter@priklad.sk'))->assertSessionHasErrors('email');
        $this->post($url, $this->form('peter.novy@priklad.sk'))->assertRedirect('/firmy');
        $user = User::firstWhere('email', 'peter.novy@priklad.sk');
        $this->assertAuthenticatedAs($user);
        $this->assertTrue($user->memberships()->sole()->active());

        $this->asGuest();
        $this->get($url)->assertSee('Pozvánka neplatí');
        $this->post($url, $this->form('dalsi@priklad.sk'))->assertRedirect($url);
        $this->assertNull(User::firstWhere('email', 'dalsi@priklad.sk'));
    }

    public function test_existing_account_accepts_an_invitation_after_login(): void
    {
        $url = Invitation::issue($this->second, 'spravca@priklad.sk', Role::Employee);
        $this->get($url.'/prihlasenie')->assertRedirect('/prihlasenie');
        $this->post('/prihlasenie', ['email' => 'spravca@priklad.sk', 'password' => self::PASSWORD])->assertRedirect($url);
        $this->post($url)->assertRedirect('/firmy');
        $this->assertSame(2, $this->serverAdmin->memberships()->count());
        $this->get('/firmy')->assertSee('Prvá')->assertSee('Druhá');
    }

    public function test_admin_cannot_change_himself_or_members_of_another_company(): void
    {
        $own = $this->second->memberships()->sole();
        $foreign = $this->first->memberships()->sole();
        $this->actingAs($this->owner);
        $this->put("/admin/firmy/{$this->second->id}/zamestnanci/{$own->id}", ['role' => 'employee'])->assertForbidden();
        $this->put("/admin/firmy/{$this->second->id}/zamestnanci/{$foreign->id}", ['role' => 'employee'])->assertNotFound();
        $this->put("/admin/firmy/{$this->first->id}/zamestnanci/{$foreign->id}", ['role' => 'employee'])->assertForbidden();
        $this->assertTrue($own->refresh()->isAdmin() && $foreign->refresh()->isAdmin());
    }

    public function test_admin_resets_only_accounts_that_belong_nowhere_else(): void
    {
        $user = $this->user('peter@priklad.sk');
        $membership = $this->member($this->second, $user);
        $url = "/admin/firmy/{$this->second->id}/zamestnanci/{$membership->id}";
        $this->actingAs($this->owner)->post("$url/heslo")->assertSessionHas('link');
        $this->assertSame(1, PasswordLink::count());

        // Vstup do ďalšej firmy zruší aj odkaz, ktorý už bol vydaný.
        $this->member($this->first, $user);
        $this->assertSame(0, PasswordLink::count());
        $this->post("$url/heslo")->assertForbidden();
        $this->delete("$url/overenie")->assertForbidden();

        // Správca servera v cudzej firme nesmie prísť o svoje konto.
        $admin = $this->member($this->second, $this->serverAdmin);
        $this->post("/admin/firmy/{$this->second->id}/zamestnanci/{$admin->id}/heslo")->assertForbidden();
    }

    public function test_server_admin_sees_the_list_but_not_inside(): void
    {
        $this->actingAs($this->serverAdmin);
        $this->get('/admin/server')->assertOk()->assertSee('Druhá');
        $this->get("/admin/firmy/{$this->second->id}/zamestnanci")->assertForbidden();

        $this->put("/admin/server/firmy/{$this->second->id}", ['active' => 0]);
        $this->actingAs($this->owner)->get("/admin/firmy/{$this->second->id}/zamestnanci")->assertForbidden();
        $this->get('/firmy')->assertSee('Firma je pozastavená');
        $this->assertNull(Company::byKey($this->second->key));
        $this->actingAs($this->serverAdmin)->put("/admin/server/firmy/{$this->second->id}", ['active' => 1]);
        $this->actingAs($this->owner)->get("/admin/firmy/{$this->second->id}/zamestnanci")->assertOk();
    }

    public function test_every_admin_page_renders(): void
    {
        $this->member($this->second, $this->user('caka@priklad.sk'), status: MembershipStatus::Pending);
        $member = $this->member($this->second, $this->user('peter@priklad.sk'));
        Invitation::issue($this->second, 'novy@priklad.sk', Role::Admin);
        $this->actingAs($this->owner);
        $base = "/admin/firmy/{$this->second->id}";
        $this->get('/admin')->assertRedirect("$base/zamestnanci");
        $this->get("$base/zamestnanci")->assertOk()->assertSee(['caka@priklad.sk', 'novy@priklad.sk', $this->second->key]);
        $this->get("$base/zamestnanci/{$member->id}")->assertOk()->assertSee('Vytvoriť odkaz na heslo');
        $this->put("$base/nastavenia", ['company' => 'Nová', 'redmine_url' => 'javascript:alert(1)'])->assertSessionHasErrors('redmine_url');
        $this->put("$base/nastavenia", ['company' => 'Nová', 'redmine_url' => 'https://redmine.priklad.sk'])->assertSessionHasNoErrors();
        $this->get("$base/nastavenia")->assertOk()->assertSee('https://redmine.priklad.sk')
            ->assertHeader('Content-Security-Policy');
        $this->get('/konto')->assertOk();
        $this->get('/nic-take')->assertNotFound()->assertSee('Stránka tu nie je');
    }
}
