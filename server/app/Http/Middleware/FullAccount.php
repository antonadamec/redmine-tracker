<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/** Zmeny konta a ďalších firiem nesmú ísť cez prihlásenie, ktoré patrí jednej firme. */
class FullAccount
{
    public function handle(Request $request, Closure $next): Response
    {
        if ($request->user()?->only === null) {
            return $next($request);
        }
        $message = 'Prihlásili ste sa firemným kontom, ktoré platí len pre jednu firmu. Na toto sa prihláste e-mailom a heslom.';
        abort_if($request->is('api/*'), 422, $message);

        return redirect()->route('companies')->withErrors(['limit' => $message]);
    }
}
