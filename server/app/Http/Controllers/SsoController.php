<?php

namespace App\Http\Controllers;

use App\Enums\MembershipStatus;
use App\Enums\Role;
use App\Models\Company;
use App\Models\Identity;
use App\Models\Membership;
use App\Models\User;
use App\Support\OpenId;
use DomainException;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\Cookie;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\View\View;

/**
 * Firemné prihlásenie. Poskytovateľa si nastavuje firma sama, preto jeho
 * potvrdenie platí len v nej. Kto už na serveri konto má, prepojí ho až po
 * prihlásení heslom: samotný e-mail od poskytovateľa ako dôkaz nestačí.
 */
class SsoController
{
    /** Firma, na ktorú je prihlásenie obmedzené. */
    public const SESSION = 'sso.company';

    /** Naposledy použitá firma, aby ju človek nemusel zadávať znova. */
    public const COOKIE = 'firma';

    private const PENDING = 'sso.pending';

    private const LINK = 'sso.link';

    public function start(Request $request, string $slug): RedirectResponse
    {
        $company = $this->company($slug);
        [$state, $nonce, $verifier] = [Str::random(40), Str::random(40), Str::random(64)];
        try {
            $url = (new OpenId($company->sso))->authorizationUrl(route('sso.callback', $slug), $state, $nonce, $verifier);
        } catch (DomainException $e) {
            return $this->fail($request, $e->getMessage());
        }
        $request->session()->put(self::PENDING, [
            'company' => $company->id, 'state' => $state, 'nonce' => $nonce, 'verifier' => $verifier,
            'until' => now()->addMinutes(15)->timestamp,
        ]);

        return redirect()->away($url);
    }

    public function callback(Request $request, string $slug): RedirectResponse
    {
        $company = $this->company($slug);
        $pending = $request->session()->pull(self::PENDING);
        if (! $pending || $pending['company'] !== $company->id || $pending['until'] < now()->timestamp
            || ! hash_equals($pending['state'], $request->string('state')->value())) {
            return $this->fail($request, 'Prihlásenie vypršalo, skúste to znova.');
        }
        if (! $request->filled('code')) {
            return $this->fail($request, 'Prihlásenie ste u poskytovateľa nedokončili.');
        }
        try {
            $person = (new OpenId($company->sso))->person($request->string('code')->value(),
                route('sso.callback', $slug), $pending['nonce'], $pending['verifier']);
        } catch (DomainException $e) {
            return $this->fail($request, $e->getMessage());
        }
        $hash = hash('sha256', $company->sso['issuer'].'|'.$person['subject']);
        $identity = Identity::with('user')->firstWhere(['company_id' => $company->id, 'subject_hash' => $hash]);

        $current = $request->user();
        if ($current && $current->only === null) {
            return match ($identity?->user_id) {
                null => $this->askToLink($request, $company, $hash, $person['email'], 'sso.link'),
                $current->id => redirect()->route('companies')
                    ->with('status', "Firemné prihlásenie do firmy {$company->name} funguje a je prepojené s vaším kontom."),
                default => $this->fail($request, 'Toto firemné konto je prepojené s iným kontom na serveri.'),
            };
        }
        if ($identity) {
            // Zamietnutá žiadosť členstvo zmazala, vznikne nová.
            $this->admit($company, $identity->user);

            return $this->signIn($request, $company, $identity->user);
        }
        if (User::where('email', $person['email'])->exists()) {
            return $this->askToLink($request, $company, $hash, $person['email'], 'login')
                ->withInput(['email' => $person['email']])
                ->with('status', "Konto {$person['email']} už na serveri je. Prihláste sa raz heslom a firemné prihlásenie s ním prepojíte.");
        }
        try {
            $user = DB::transaction(function () use ($company, $person, $hash) {
                $user = User::create(['name' => $person['name'], 'email' => $person['email']]);
                $this->connect($company, $user, $hash, $person['email']);

                return $user;
            });
        } catch (UniqueConstraintViolationException) {
            return $this->fail($request, 'Prihlásenie prebehlo dvakrát naraz, skúste to znova.');
        }

        return $this->signIn($request, $company, $user);
    }

    /** Prepojenie potvrdí človek sám, prihlásenie mohol do prehliadača podstrčiť niekto iný. */
    public function confirm(Request $request): View|RedirectResponse
    {
        [$link, $company] = $this->link($request);

        return $company
            ? view('auth.link', ['company' => $company, 'email' => $link['email']])
            : $this->fail($request, 'Prepojenie vypršalo, skúste to znova.');
    }

    public function connectAccount(Request $request): RedirectResponse
    {
        [$link, $company] = $this->link($request);
        if (! $company) {
            return $this->fail($request, 'Prepojenie vypršalo, skúste to znova.');
        }
        $request->session()->forget(self::LINK);
        try {
            $membership = DB::transaction(fn () => $this->connect($company, $request->user(), $link['hash'], $link['email']));
        } catch (UniqueConstraintViolationException) {
            return $this->fail($request, 'Toto firemné konto je už prepojené.');
        }

        return redirect()->to($link['next'] ?? route('companies'))->with('status', "Firemné konto {$link['email']} je prepojené."
            .($membership->pending() ? " Žiadosť o pripojenie k firme {$company->name} čaká na jej správcu." : ''));
    }

    public function unlink(Request $request, Identity $identity): RedirectResponse
    {
        abort_unless($identity->user_id === $request->user()->id, 404);
        $identity->delete();

        return redirect()->route('account')->with('status', "Firemné konto {$identity->email} je odpojené.");
    }

    private function company(string $slug): Company
    {
        return Company::where(['slug' => $slug, 'active' => true])->whereNotNull('sso')->firstOrFail();
    }

    private function signIn(Request $request, Company $company, User $user): RedirectResponse
    {
        $request->session()->put(self::SESSION, $company->id);
        // Bez „zostať prihlásený“: trvalé prihlásenie by rozsah firmy nemalo.
        Auth::login($user);
        $request->session()->regenerate();
        Cookie::queue(Cookie::forever(self::COOKIE, $company->slug));

        return redirect()->intended(route('home'));
    }

    private function connect(Company $company, User $user, string $hash, string $email): Membership
    {
        Identity::create(['company_id' => $company->id, 'user_id' => $user->id, 'subject_hash' => $hash, 'email' => $email]);

        return $this->admit($company, $user);
    }

    private function admit(Company $company, User $user): Membership
    {
        return $company->memberships()->firstOrCreate(['user_id' => $user->id], [
            'role' => Role::Employee,
            'status' => $company->sso['auto'] ? MembershipStatus::Active : MembershipStatus::Pending,
        ]);
    }

    private function askToLink(Request $request, Company $company, string $hash, string $email, string $route): RedirectResponse
    {
        $request->session()->put(self::LINK, [
            'company' => $company->id, 'hash' => $hash, 'email' => $email,
            'until' => now()->addMinutes(15)->timestamp,
            // Kam človek pôvodne šiel, napríklad potvrdiť appku.
            'next' => $request->session()->pull('url.intended'),
        ]);
        $request->session()->put('url.intended', route('sso.link'));

        return redirect()->route($route);
    }

    /** @return array{?array, ?Company} */
    private function link(Request $request): array
    {
        $link = $request->session()->get(self::LINK);

        return $link && $link['until'] > now()->timestamp
            ? [$link, Company::where('active', true)->whereNotNull('sso')->find($link['company'])]
            : [null, null];
    }

    private function fail(Request $request, string $message): RedirectResponse
    {
        return redirect()->route($request->user() ? 'companies' : 'login')->withErrors(['limit' => $message]);
    }
}
