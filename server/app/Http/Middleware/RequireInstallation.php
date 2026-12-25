<?php

namespace App\Http\Middleware;

use App\Support\Installation;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/** Pred inštaláciou pustí len k sprievodcovi, po nej k nemu už nikoho. */
class RequireInstallation
{
    public function __construct(private Installation $installation) {}

    public function handle(Request $request, Closure $next): Response
    {
        $wizard = $request->routeIs('install.*');
        if ($this->installation->installed() === $wizard) {
            return redirect()->route($wizard ? 'login' : 'install.code');
        }

        return $next($request);
    }
}
