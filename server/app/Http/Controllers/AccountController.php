<?php

namespace App\Http\Controllers;

use App\Models\PasswordLink;
use App\Support\TwoFactor;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Validation\Rules\Password;
use Illuminate\View\View;

class AccountController
{
    public function edit(Request $request, TwoFactor $twoFactor): View
    {
        $user = $request->user();

        return view('account', [
            'user' => $user,
            'qr' => $user->two_factor_secret && ! $user->hasTwoFactor() ? $twoFactor->qrCode($user) : null,
        ]);
    }

    public function update(Request $request): RedirectResponse
    {
        $request->user()->update($request->validate(['name' => ['required', 'string', 'max:255']]));

        return back()->with('status', 'Meno je uložené.');
    }

    public function password(Request $request): RedirectResponse
    {
        $data = $request->validateWithBag('password', [
            'current_password' => ['required', 'string', 'current_password'],
            'password' => ['required', 'string', 'confirmed', Password::default()],
        ]);
        $user = $request->user();
        $user->update(['password' => $data['password']]);
        PasswordLink::where('user_id', $user->id)->delete();
        // Ostatné prehliadače sa odhlásia, tento ostane.
        Auth::login($user);
        $request->session()->regenerate();

        return back()->with('status', 'Heslo je zmenené. Na ostatných zariadeniach sa treba prihlásiť znova.');
    }
}
