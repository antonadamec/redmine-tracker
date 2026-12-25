<?php

namespace App\Http\Controllers;

use App\Models\PasswordLink;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rules\Password;
use Illuminate\View\View;

class PasswordLinkController
{
    public function edit(string $token): View
    {
        return view('auth.password', ['link' => PasswordLink::valid($token)]);
    }

    public function update(Request $request, string $token): RedirectResponse
    {
        $data = $request->validate(['password' => ['required', 'string', 'confirmed', Password::default()]]);
        $link = PasswordLink::valid($token);
        // Zmazanie rozhodne, kto odkaz použil, keby prišiel dvakrát naraz.
        if (! $link || PasswordLink::where('token_hash', $link->token_hash)->delete() !== 1) {
            return redirect()->route('password.edit', $token);
        }
        $link->user->update(['password' => $data['password']]);
        $link->user->devices()->delete();

        // Prihlásenie ide bežnou cestou, aby sa neobišlo dvojfázové overenie.
        return redirect()->route('login')->with('status', 'Heslo je nastavené, môžete sa prihlásiť.');
    }
}
