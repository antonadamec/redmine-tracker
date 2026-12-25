<?php

namespace App\Http\Controllers;

use App\Support\TwoFactor;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;

/** Zapnutie a vypnutie dvojfázového overenia na vlastnom konte. */
class TwoFactorController
{
    public function __construct(private TwoFactor $twoFactor) {}

    public function prepare(Request $request): RedirectResponse
    {
        $this->confirmPassword($request);
        // Zapnuté overenie sa nesmie potichu vymeniť, najprv ho treba vypnúť.
        abort_if($request->user()->hasTwoFactor(), 409);
        $this->twoFactor->prepare($request->user());

        return redirect()->route('account')->withFragment('overenie');
    }

    public function confirm(Request $request): RedirectResponse
    {
        abort_if($request->user()->hasTwoFactor(), 409);
        $request->validate(['code' => ['required', 'string', 'max:50']]);
        $codes = $this->twoFactor->confirm($request->user(), $request->input('code'));

        return $codes === null
            ? back()->withErrors(['code' => 'Kód nesedí. Skontrolujte, či má telefón správny čas.'])
            : redirect()->route('account')->with([
                'status' => 'Dvojfázové overenie je zapnuté.',
                'recovery_codes' => $codes,
            ]);
    }

    public function disable(Request $request): RedirectResponse
    {
        $this->confirmPassword($request);
        $this->twoFactor->disable($request->user());

        return redirect()->route('account')->with('status', 'Dvojfázové overenie je vypnuté.');
    }

    private function confirmPassword(Request $request): void
    {
        $request->validateWithBag('twoFactor', ['current_password' => ['required', 'string', 'current_password']]);
    }
}
