<?php

namespace App\Support;

use DomainException;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Client\Response;
use Illuminate\Support\Facades\Http;

/** Volania do Redmine firmy. */
class Redmine
{
    /** Čo appky z Redmine potrebujú. Nič iné server neprepošle. */
    private const ALLOWED = [
        'GET' => '#^(users/current|projects(/\d+(/(versions|memberships))?)?|trackers|issue_statuses'
            .'|enumerations/(issue_priorities|time_entry_activities)|issues(/\d+)?|search|time_entries)\.json$#D',
        'POST' => '#^(issues|time_entries)\.json$#D',
    ];

    public static function allowed(string $method, string $path): bool
    {
        return isset(self::ALLOWED[$method]) && preg_match(self::ALLOWED[$method], $path) === 1;
    }

    /** @throws DomainException s vetou pre človeka */
    public static function call(string $base, string $key, string $method, string $path, array $query = [], ?string $body = null): Response
    {
        $request = Http::withHeaders(['X-Redmine-API-Key' => $key, 'Accept' => 'application/json'])
            ->withOptions(Address::options($base))
            ->connectTimeout(8)->timeout(20);
        if ($body !== null) {
            $request->withBody($body, 'application/json; charset=utf-8');
        }

        return $request->send($method, "$base/$path", $query === [] ? [] : ['query' => $query]);
    }

    /** Overí kľúč a vráti meno jeho majiteľa. */
    public static function userOf(string $base, string $key): string
    {
        try {
            $response = self::call($base, $key, 'GET', 'users/current.json');
        } catch (ConnectionException) {
            throw new DomainException('Redmine nie je zo servera dostupný.');
        }
        if ($response->status() === 401) {
            throw new DomainException('API kľúč nie je platný.');
        }
        $user = $response->successful() ? $response->json('user') : null;
        if (! is_array($user)) {
            throw new DomainException('Na adrese firmy neodpovedá Redmine s povoleným REST API.');
        }

        return trim(($user['firstname'] ?? '').' '.($user['lastname'] ?? '')) ?: (string) ($user['login'] ?? '');
    }
}
