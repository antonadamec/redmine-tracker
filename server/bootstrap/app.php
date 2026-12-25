<?php

use App\Http\Middleware\ActiveMember;
use App\Http\Middleware\FullAccount;
use App\Http\Middleware\RequireInstallation;
use App\Http\Middleware\SecurityHeaders;
use App\Http\Middleware\SessionOrDevice;
use Illuminate\Contracts\Auth\Middleware\AuthenticatesRequests;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Request;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        apiPrefix: 'api/v1',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        $middleware->web(prepend: [SecurityHeaders::class], append: [RequireInstallation::class]);
        $middleware->api(prepend: [SecurityHeaders::class]);
        $middleware->alias(['client' => SessionOrDevice::class, 'member' => ActiveMember::class, 'full' => FullAccount::class]);
        // Pred prihlásením, inak by sa k sprievodcovi išlo cez prihlasovaciu stránku.
        $middleware->prependToPriorityList(AuthenticatesRequests::class, RequireInstallation::class);
        $middleware->prependToPriorityList(AuthenticatesRequests::class, SessionOrDevice::class);
        // Zmena hesla odhlási ostatné prehliadače.
        $middleware->authenticateSessions();
        $middleware->redirectGuestsTo(fn () => route('login'));
        $middleware->redirectUsersTo(fn () => route('home'));
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        $exceptions->shouldRenderJsonWhen(fn (Request $request) => $request->is('api/*'));
        $exceptions->dontFlash(['code']);
    })->create();
