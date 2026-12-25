<?php

namespace App\Http\Controllers;

use App\Models\DeviceRequest;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\View\View;

/** Appka sem pošle človeka, aby ju po prihlásení potvrdil. */
class ConnectController
{
    public function show(string $code): View
    {
        return view('connect', ['connect' => DeviceRequest::waiting($code)]);
    }

    public function approve(Request $request, string $code): RedirectResponse
    {
        $user = $request->user();
        abort_if($user->only === 0, 403);
        $approved = DeviceRequest::where('id', DeviceRequest::waiting($code)?->id)
            ->whereNull('user_id')->update(['user_id' => $user->id, 'company_id' => $user->only]);

        return $approved === 1
            ? redirect()->route('companies')->with('status', 'Appka je prihlásená, môžete sa do nej vrátiť.')
            : redirect()->route('connect', $code);
    }

    public function reject(string $code): RedirectResponse
    {
        DeviceRequest::waiting($code)?->delete();

        return redirect()->route('companies')->with('status', 'Prihlásenie appky ste odmietli.');
    }
}
