<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class SecurityHeaders
{
    public function handle(Request $request, Closure $next): Response
    {
        $response = $next($request);
        // Tracker potrebuje voľnejšie pravidlá a nastaví si ich sám.
        if (! $response->headers->has('Content-Security-Policy')) {
            $response->headers->set('Content-Security-Policy', "default-src 'self'; object-src 'none'; base-uri 'none'; form-action 'self'; frame-ancestors 'none'");
        }
        $response->headers->add([
            'X-Content-Type-Options' => 'nosniff',
            // V adrese môže byť jednorazový odkaz na heslo.
            'Referrer-Policy' => 'same-origin',
            'Cache-Control' => 'no-store, private',
        ]);

        return $response;
    }
}
