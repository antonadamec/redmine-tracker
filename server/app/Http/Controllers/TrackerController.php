<?php

namespace App\Http\Controllers;

use App\Models\Membership;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;

/**
 * Tracker prihláseného človeka. Je to tá istá appka ako pre Windows,
 * zostavená pre web, a so serverom hovorí cez rovnaké API.
 */
class TrackerController
{
    // Flutter potrebuje WebAssembly a štýly vložené skriptom.
    private const CSP = "default-src 'self'; script-src 'self' 'wasm-unsafe-eval'; style-src 'self' 'unsafe-inline'; "
        ."img-src 'self' data: blob:; font-src 'self' data:; worker-src 'self' blob:; "
        ."connect-src 'self' data: blob: https://*.firebaseio.com https://*.firebasedatabase.app https://identitytoolkit.googleapis.com; "
        ."object-src 'none'; base-uri 'self'; form-action 'self'; frame-ancestors 'none'";

    public function __invoke(Request $request): Response|RedirectResponse
    {
        $page = config('tracker.web').'/index.html';
        $member = $request->user()->memberships()->with('company')->get()
            ->contains(fn (Membership $membership) => $membership->active());
        if (! $member || ! is_file($page)) {
            $request->session()->reflash();

            return redirect()->route('companies');
        }
        $html = preg_replace('/<base href="[^"]*">/', '<base href="/tracker/"><meta name="tracker-server" content="/">',
            file_get_contents($page), 1);

        return response($html)->withHeaders(['Content-Security-Policy' => self::CSP]);
    }
}
