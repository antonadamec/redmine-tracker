<?php

namespace App\Providers;

use App\Http\Controllers\LoginController;
use App\Http\Controllers\SsoController;
use App\Models\Company;
use App\Models\Device;
use App\Models\User;
use App\Support\Setting;
use Illuminate\Auth\Events\Authenticated;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\Gate;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Facades\URL;
use Illuminate\Support\ServiceProvider;
use Illuminate\Validation\Rules\Password;

class AppServiceProvider extends ServiceProvider
{
    public function boot(): void
    {
        if (config('app.fixed_url')) {
            URL::forceRootUrl(config('app.url'));
            URL::forceScheme(parse_url(config('app.url'), PHP_URL_SCHEME));
        }

        Auth::viaRequest('device', fn (Request $request) => Device::userByToken($request->bearerToken()));

        // Firemné prihlásenie si rozsah nesie v session.
        Event::listen(function (Authenticated $event) {
            $company = $event->guard === 'web' ? session(SsoController::SESSION) : null;
            if ($company !== null) {
                $event->user->only = Company::whereKey($company)->whereNotNull('sso')->exists() ? $company : 0;
            }
        });

        Password::defaults(fn () => Password::min(10)->max(200));

        Gate::define('server', fn (User $user) => $user->administersServer());
        Gate::define('company', fn (User $user, Company $company) => $user->administers($company));
        Gate::define('found', fn (User $user) => $user->only === null
            && ($user->server_admin || Setting::registrationAllowed()));

        $tooMany = function (Request $request, array $headers) {
            $message = "Priveľa pokusov. Skúste znova o {$headers['Retry-After']} s.";

            return $request->is('api/*')
                ? response()->json(['message' => $message], 429, $headers)
                : back()->withInput($request->except('password', 'password_confirmation', 'current_password', 'code'))
                    ->withErrors(['limit' => $message]);
        };

        RateLimiter::for('code', fn (Request $request) => Limit::perMinute(10)
            ->by($request->ip())->response($tooMany));

        // Registrácia, pripojenie kľúčom, pozvánky, zmena hesla.
        RateLimiter::for('account', fn (Request $request) => Limit::perMinute(20)
            ->by($request->ip())->response($tooMany));

        // Ráno sa z jednej kancelárie prihlasuje celá firma.
        RateLimiter::for('sso', fn (Request $request) => Limit::perMinute(120)
            ->by($request->ip())->response($tooMany));

        // Appka sa pýta každé tri sekundy, za jednou adresou ich môže byť viac.
        RateLimiter::for('connect', fn (Request $request) => Limit::perMinute(600)
            ->by($request->ip())->response($tooMany));

        // Na konto, nie na adresu: kto pozná heslo, nesmie kód uhádnuť z viacerých miest.
        RateLimiter::for('two-factor', function (Request $request) use ($tooMany) {
            $user = $request->session()->get(LoginController::PENDING.'.id', $request->user()?->id);

            return [
                Limit::perMinute(5)->by("minute|$user")->response($tooMany),
                Limit::perHour(30)->by("hour|$user")->response($tooMany),
            ];
        });

        RateLimiter::for('login', fn (Request $request) => [
            Limit::perMinute(30)->by('ip|'.$request->ip())->response($tooMany),
            Limit::perMinute(5)->response($tooMany)
                ->by('login|'.sha1(mb_strtolower(trim($request->string('email')))).'|'.$request->ip()),
        ]);
    }
}
