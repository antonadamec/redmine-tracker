<?php

use App\Http\Middleware\RequireInstallation;
use App\Http\Middleware\SecurityHeaders;
use Illuminate\Contracts\Auth\Middleware\AuthenticatesRequests;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        $middleware->web(prepend: [SecurityHeaders::class], append: [RequireInstallation::class]);
        // Pred prihlásením, inak by sa k sprievodcovi išlo cez prihlasovaciu stránku.
        $middleware->prependToPriorityList(AuthenticatesRequests::class, RequireInstallation::class);
        // Zmena hesla odhlási ostatné prehliadače.
        $middleware->authenticateSessions();
        $middleware->redirectGuestsTo(fn () => route('login'));
        $middleware->redirectUsersTo(fn () => route('home'));
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        $exceptions->dontFlash(['code']);
    })->create();
