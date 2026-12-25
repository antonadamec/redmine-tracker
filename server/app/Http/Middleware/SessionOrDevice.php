<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Cookie\Middleware\EncryptCookies;
use Illuminate\Foundation\Http\Middleware\PreventRequestForgery;
use Illuminate\Http\Request;
use Illuminate\Pipeline\Pipeline;
use Illuminate\Session\Middleware\AuthenticateSession;
use Illuminate\Session\Middleware\StartSession;
use Illuminate\Support\Facades\Auth;
use Symfony\Component\HttpFoundation\Response;

/**
 * API používa appka so svojím tokenom, alebo tracker na webe s prihlásením
 * z prehliadača. To druhé potrebuje session aj ochranu pred cudzími stránkami.
 */
class SessionOrDevice
{
    public function __construct(private Pipeline $pipeline) {}

    public function handle(Request $request, Closure $next): Response
    {
        $request->headers->set('Accept', 'application/json');
        $device = $request->bearerToken() !== null;
        Auth::shouldUse($device ? 'device' : 'web');

        return $this->pipeline->send($request)
            ->through($device ? [] : [
                EncryptCookies::class,
                StartSession::class,
                PreventRequestForgery::class,
                AuthenticateSession::class,
            ])
            ->then($next);
    }
}
