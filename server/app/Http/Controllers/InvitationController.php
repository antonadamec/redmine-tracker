<?php

namespace App\Http\Controllers;

use App\Models\Invitation;
use App\Models\User;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\View\View;

class InvitationController
{
    public function show(string $token): View
    {
        return view('auth.invitation', ['token' => $token, 'invitation' => Invitation::valid($token)]);
    }

    /** Kto už konto má, prihlási sa a vráti sa k pozvánke. */
    public function login(string $token): RedirectResponse
    {
        session()->put('url.intended', route('invitation', $token));

        return redirect()->route('login');
    }

    public function accept(Request $request, string $token): RedirectResponse
    {
        $invitation = Invitation::valid($token);
        if (! $invitation) {
            return redirect()->route('invitation', $token);
        }

        $user = $request->user();
        $new = $user ? null : $request->validate(RegisterController::accountRules());
        $user = DB::transaction(function () use ($invitation, $user, $new) {
            $user ??= User::create($new);
            // Výnimka zruší aj práve založené konto.
            abort_unless($invitation->accept($user), 409);

            return $user;
        });
        if ($new) {
            Auth::login($user);
            $request->session()->regenerate();
        }

        return redirect()->route('companies')->with('status', "Firma {$invitation->company->name} pribudla medzi vaše firmy.");
    }
}
