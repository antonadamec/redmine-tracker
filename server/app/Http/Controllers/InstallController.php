<?php

namespace App\Http\Controllers;

use App\Support\Installation;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Validation\Rules\Password;
use Illuminate\View\View;

class InstallController
{
    private const VERIFIED = 'install.verified_until';

    public function __construct(private Installation $installation) {}

    public function code(Request $request): View|RedirectResponse
    {
        return $this->verified($request) ? redirect()->route('install.admin') : view('install.code');
    }

    public function redeem(Request $request): RedirectResponse
    {
        $request->validate(['code' => ['required', 'string', 'max:50']]);
        if (! $this->installation->redeem($request->input('code'))) {
            return back()->withErrors(['code' => 'Kód nesedí alebo už neplatí.']);
        }
        $request->session()->regenerate();
        $request->session()->put(self::VERIFIED, now()->addHour()->timestamp);

        return redirect()->route('install.admin');
    }

    public function admin(Request $request): View|RedirectResponse
    {
        return $this->verified($request) ? view('install.admin') : redirect()->route('install.code');
    }

    public function complete(Request $request): RedirectResponse
    {
        if (! $this->verified($request)) {
            return redirect()->route('install.code');
        }
        $data = $request->validate([
            'name' => ['required', 'string', 'max:255'],
            'email' => ['required', 'email:filter', 'max:255'],
            'password' => ['required', 'string', 'confirmed', Password::default()],
            'company' => ['required', 'string', 'max:255'],
        ]);
        $user = $this->installation->complete($data, $request->boolean('registration'));
        $request->session()->forget(self::VERIFIED);
        if (! $user) {
            return redirect()->route('login');
        }
        Auth::login($user);
        $request->session()->regenerate();

        return redirect()->route('admin.settings', $user->administeredCompanies()->first())
            ->with('status', 'Server je pripravený. Doplňte adresu Redmine a potom pozvite zamestnancov.');
    }

    private function verified(Request $request): bool
    {
        return $request->session()->get(self::VERIFIED, 0) > now()->timestamp;
    }
}
