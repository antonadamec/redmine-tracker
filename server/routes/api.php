<?php

use App\Http\Controllers\Api\ConnectController;
use App\Http\Controllers\Api\EntryController;
use App\Http\Controllers\Api\MeController;
use App\Http\Controllers\Api\RedmineController;
use App\Http\Controllers\Api\SettingController;
use Illuminate\Support\Facades\Route;

Route::controller(ConnectController::class)->prefix('connect')->group(function () {
    Route::post('/', 'start')->middleware('throttle:account');
    Route::post('token', 'token')->middleware('throttle:connect');
});

Route::middleware(['client', 'auth'])->group(function () {
    Route::controller(MeController::class)->group(function () {
        Route::get('me', 'show');
        Route::post('companies/join', 'join')->middleware(['full', 'throttle:code']);
        Route::delete('device', 'signOut');
    });

    Route::prefix('companies/{company}')->whereNumber('company')->middleware('member')->group(function () {
        Route::controller(EntryController::class)->group(function () {
            Route::get('entries', 'index');
            Route::post('entries', 'store');
            Route::get('entries/{uid}', 'show')->where('uid', '[0-9a-f]{32}');
            Route::put('entries/{uid}', 'update')->where('uid', '[0-9a-f]{32}');
        });
        Route::controller(SettingController::class)->group(function () {
            Route::get('settings', 'index');
            Route::get('settings/version', 'version');
            Route::patch('settings', 'update');
            Route::get('live', 'live');
        });
        Route::controller(RedmineController::class)->group(function () {
            Route::put('redmine-key', 'connect')->middleware('throttle:account');
            Route::delete('redmine-key', 'disconnect');
            Route::match(['get', 'post'], 'redmine/{path}', 'forward')->where('path', '.*');
        });
    });
});
