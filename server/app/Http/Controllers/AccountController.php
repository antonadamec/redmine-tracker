<?php

namespace App\Http\Controllers;

use App\Models\Device;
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
            'identities' => $user->identities()->with('company')->get(),
            'devices' => $user->devices()
                ->when($user->only !== null, fn ($query) => $query->where('company_id', $user->only))->orderByDesc('last_used_at')->get(),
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
        $user->devices()->delete();
        // Ostatné prehliadače aj appky sa odhlásia, tento prehliadač ostane.
        Auth::login($user);
        $request->session()->regenerate();

        return back()->with('status', 'Heslo je zmenené. Na ostatných zariadeniach a v appkách sa treba prihlásiť znova.');
    }

    public function signOut(Request $request, Device $device): RedirectResponse
    {
        $user = $request->user();
        abort_unless($device->user_id === $user->id && in_array($user->only, [null, $device->company_id], true), 404);
        $device->delete();

        return back()->with('status', "Appka na zariadení {$device->name} je odhlásená.");
    }
}
