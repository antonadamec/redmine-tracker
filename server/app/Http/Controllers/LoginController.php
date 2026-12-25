<?php

namespace App\Http\Controllers;

use App\Models\Company;
use App\Models\User;
use App\Support\Setting;
use App\Support\TwoFactor;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\View\View;

class LoginController
{
    /** Kto zadal správne heslo a ešte musí zadať kód z autentifikátora. */
    public const PENDING = 'login.pending';

    public function show(Request $request): View
    {
        $slug = $request->string('firma')->trim()->lower()->value();
        $companies = Company::where('active', true)->whereNotNull('sso')->where(fn ($query) => $query
            ->whereIn('slug', array_filter([$slug, $request->cookie(SsoController::COOKIE)]))
            ->orWhere('id', Setting::loginCompany()))->orderBy('name')->get();

        return view('auth.login', [
            'registration' => Setting::registrationAllowed(),
            'companies' => $companies,
            'unknown' => $slug !== '' && ! $companies->contains('slug', $slug),
        ]);
    }

    public function login(Request $request): RedirectResponse
    {
        $data = $request->validate([
            'email' => ['required', 'email:filter', 'max:255'],
            'password' => ['required', 'string', 'max:200'],
        ]);
        $data['email'] = mb_strtolower($data['email']);
        if (! Auth::validate($data)) {
            return back()->withInput($request->only('email', 'remember'))
                ->withErrors(['email' => 'E-mail alebo heslo nesedí.']);
        }

        $user = Auth::getLastAttempted();
        if ($user->hasTwoFactor()) {
            $request->session()->regenerate();
            $request->session()->put(self::PENDING, [
                'id' => $user->id,
                // Zmena hesla medzitým prihlásenie zruší.
                'password' => hash('sha256', $user->password),
                'remember' => $request->boolean('remember'),
                'until' => now()->addMinutes(10)->timestamp,
            ]);

            return redirect()->route('login.challenge');
        }

        return $this->finish($request, $user, $request->boolean('remember'));
    }

    public function challenge(Request $request): View|RedirectResponse
    {
        return $this->pending($request) ? view('auth.challenge') : redirect()->route('login');
    }

    public function verify(Request $request, TwoFactor $twoFactor): RedirectResponse
    {
        $user = $this->pending($request);
        if (! $user) {
            return redirect()->route('login')->withErrors(['email' => 'Prihlásenie vypršalo, skúste to znova.']);
        }
        $request->validate(['code' => ['required', 'string', 'max:50']]);
        if (! $twoFactor->verify($user, $request->input('code'))) {
            return back()->withErrors(['code' => 'Kód nesedí alebo ste ho už použili.']);
        }
        $remember = $request->session()->pull(self::PENDING)['remember'];

        return $this->finish($request, $user, $remember);
    }

    public function logout(Request $request): RedirectResponse
    {
        Auth::logout();
        $request->session()->invalidate();
        $request->session()->regenerateToken();

        return redirect()->route('login');
    }

    private function pending(Request $request): ?User
    {
        $pending = $request->session()->get(self::PENDING);
        if (! $pending || $pending['until'] < now()->timestamp) {
            return null;
        }
        $user = User::find($pending['id']);

        return $user?->hasTwoFactor() && hash_equals($pending['password'], hash('sha256', $user->password))
            ? $user : null;
    }

    private function finish(Request $request, User $user, bool $remember): RedirectResponse
    {
        $request->session()->forget(SsoController::SESSION);
        Auth::login($user, $remember);
        $request->session()->regenerate();

        return redirect()->intended(route('home'));
    }
}
