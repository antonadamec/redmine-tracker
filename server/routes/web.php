<?php

use App\Http\Controllers\AccountController;
use App\Http\Controllers\Admin\CompanyController;
use App\Http\Controllers\Admin\MemberController;
use App\Http\Controllers\Admin\ServerController;
use App\Http\Controllers\Admin\SsoController as AdminSsoController;
use App\Http\Controllers\CompaniesController;
use App\Http\Controllers\ConnectController;
use App\Http\Controllers\InstallController;
use App\Http\Controllers\InvitationController;
use App\Http\Controllers\LoginController;
use App\Http\Controllers\PasswordLinkController;
use App\Http\Controllers\RegisterController;
use App\Http\Controllers\SsoController;
use App\Http\Controllers\TrackerController;
use App\Http\Controllers\TwoFactorController;
use Illuminate\Support\Facades\Route;

Route::controller(InstallController::class)->prefix('instalacia')->name('install.')->group(function () {
    Route::get('/', 'code')->name('code');
    Route::post('/', 'redeem')->middleware('throttle:code');
    Route::get('spravca', 'admin')->name('admin');
    Route::post('spravca', 'complete');
});

Route::middleware('guest')->group(function () {
    Route::controller(LoginController::class)->prefix('prihlasenie')->group(function () {
        Route::get('/', 'show')->name('login');
        Route::post('/', 'login')->middleware('throttle:login');
        Route::get('overenie', 'challenge')->name('login.challenge');
        Route::post('overenie', 'verify')->middleware('throttle:two-factor');
    });
    Route::controller(RegisterController::class)->prefix('registracia')->group(function () {
        Route::get('/', 'show')->name('register');
        Route::post('/', 'store')->middleware('throttle:account');
    });
});

Route::controller(SsoController::class)->prefix('prihlasenie/firma/{slug}')->middleware('throttle:sso')->group(function () {
    Route::get('/', 'start')->name('sso.start');
    Route::get('navrat', 'callback')->name('sso.callback');
});

Route::controller(InvitationController::class)->prefix('pozvanka/{token}')->group(function () {
    Route::get('/', 'show')->name('invitation');
    Route::get('prihlasenie', 'login')->name('invitation.login');
    Route::post('/', 'accept')->middleware(['full', 'throttle:account']);
});

Route::controller(PasswordLinkController::class)->prefix('heslo/{token}')->group(function () {
    Route::get('/', 'edit')->name('password.edit');
    Route::post('/', 'update')->middleware('throttle:account');
});

Route::middleware('auth')->group(function () {
    Route::post('odhlasenie', [LoginController::class, 'logout'])->name('logout');

    Route::get('/', TrackerController::class)->name('home');

    Route::controller(ConnectController::class)->prefix('pripojit/{code}')->group(function () {
        Route::get('/', 'show')->name('connect');
        Route::post('/', 'approve');
        Route::delete('/', 'reject');
    });

    Route::controller(CompaniesController::class)->group(function () {
        Route::get('firmy', 'index')->name('companies');
        Route::post('firmy', 'store')->middleware(['full', 'can:found', 'throttle:account'])->name('companies.store');
        Route::post('firmy/pripojit', 'join')->middleware(['full', 'throttle:code'])->name('companies.join');
    });

    Route::prefix('konto')->group(function () {
        Route::controller(AccountController::class)->group(function () {
            Route::get('/', 'edit')->name('account');
            Route::put('/', 'update')->middleware('full');
            Route::put('heslo', 'password')->middleware(['full', 'throttle:account'])->name('account.password');
            Route::delete('zariadenia/{device}', 'signOut')->name('account.device');
        });
        Route::controller(SsoController::class)->prefix('firemne')->middleware('full')->group(function () {
            Route::get('/', 'confirm')->name('sso.link');
            Route::post('/', 'connectAccount');
            Route::delete('{identity}', 'unlink')->name('sso.unlink');
        });
        Route::controller(TwoFactorController::class)->prefix('overenie')->middleware('full')->group(function () {
            Route::post('/', 'prepare')->middleware('throttle:account')->name('account.two-factor');
            Route::put('/', 'confirm')->middleware('throttle:two-factor');
            Route::delete('/', 'disable')->middleware('throttle:account');
        });
    });

    Route::prefix('admin')->name('admin.')->group(function () {
        Route::get('/', [CompanyController::class, 'home'])->name('home');

        Route::middleware('can:server')->controller(ServerController::class)->prefix('server')->group(function () {
            Route::get('/', 'edit')->name('server');
            Route::put('/', 'update');
            Route::put('redmine', 'internal')->name('server.redmine');
            Route::put('firmy/{company}', 'access')->name('server.company');
        });

        Route::prefix('firmy/{company}')->middleware('can:company,company')->scopeBindings()->group(function () {
            Route::controller(CompanyController::class)->group(function () {
                Route::get('nastavenia', 'edit')->name('settings');
                Route::put('nastavenia', 'update');
                Route::post('kluc', 'rotateKey')->name('key');
                Route::put('firebase', 'firebase')->middleware('throttle:account')->name('firebase');
                Route::delete('firebase', 'disconnectFirebase');
            });
            Route::controller(AdminSsoController::class)->prefix('prihlasenie')->group(function () {
                Route::get('/', 'edit')->name('sso');
                Route::put('/', 'update')->middleware('throttle:account');
                Route::delete('/', 'destroy');
            });
            Route::controller(MemberController::class)->group(function () {
                Route::get('zamestnanci', 'index')->name('members');
                Route::post('pozvanky', 'invite')->name('invitations');
                Route::delete('pozvanky/{invitation}', 'uninvite')->name('invitations.delete');
                Route::get('zamestnanci/{membership}', 'edit')->name('member');
                Route::put('zamestnanci/{membership}', 'update');
                Route::delete('zamestnanci/{membership}', 'reject');
                Route::post('zamestnanci/{membership}/heslo', 'passwordLink')->name('member.password');
                Route::delete('zamestnanci/{membership}/overenie', 'disableTwoFactor')->name('member.two-factor');
            });
        });
    });
});
