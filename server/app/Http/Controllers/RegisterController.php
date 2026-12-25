<?php

namespace App\Http\Controllers;

use App\Models\Company;
use App\Models\User;
use App\Support\Setting;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rules\Password;
use Illuminate\View\View;

/** Nové konto: buď s novou firmou, alebo s kľúčom firmy, ktorá tu už je. */
class RegisterController
{
    public function show(Request $request): View
    {
        $allowed = Setting::registrationAllowed();

        return view('auth.register', [
            'registration' => $allowed,
            'join' => ! $allowed || $request->boolean('kluc') || old('mode') === 'join',
        ]);
    }

    public function store(Request $request): RedirectResponse
    {
        $join = $request->input('mode') === 'join';
        abort_unless($join || Setting::registrationAllowed(), 403);

        $data = $request->validate([
            ...self::accountRules(),
            ...$join
                ? ['key' => ['required', 'string', 'max:50']]
                : ['company' => ['required', 'string', 'max:255']],
        ]);
        $company = $join ? Company::byKey($data['key']) : null;
        if ($join && ! $company) {
            return back()->withInput($request->except('password', 'password_confirmation'))
                ->withErrors(['key' => CompaniesController::UNKNOWN_KEY]);
        }

        $user = DB::transaction(function () use ($data, $company) {
            $user = User::create($data);
            $company
                ? CompaniesController::request($company, $user)
                : $company = Company::found($data['company'], $user);

            return $user;
        });
        Auth::login($user);
        $request->session()->regenerate();

        return $join
            ? redirect()->route('companies')->with('status', "Žiadosť o pripojenie k firme {$company->name} čaká na jej správcu.")
            : redirect()->route('admin.settings', $user->administeredCompanies()->first())
                ->with('status', 'Firma je založená. Doplňte adresu Redmine a potom pozvite zamestnancov.');
    }

    public static function accountRules(): array
    {
        return [
            'name' => ['required', 'string', 'max:255'],
            'email' => ['required', 'email:filter', 'max:255', 'unique:users'],
            'password' => ['required', 'string', 'confirmed', Password::default()],
        ];
    }
}
