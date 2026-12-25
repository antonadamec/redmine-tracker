<?php

use App\Http\Middleware\ActiveMember;
use App\Http\Middleware\RequireInstallation;
use App\Http\Middleware\SecurityHeaders;
use App\Http\Middleware\SessionOrDevice;
use Illuminate\Contracts\Auth\Middleware\AuthenticatesRequests;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        apiPrefix: 'api/v1',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        $middleware->web(prepend: [SecurityHeaders::class], append: [RequireInstallation::class]);
        $middleware->api(prepend: [SecurityHeaders::class, SessionOrDevice::class]);
        $middleware->alias(['member' => ActiveMember::class]);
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
