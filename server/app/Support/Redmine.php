<?php

namespace App\Support;

use DomainException;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Client\Response;
use Illuminate\Support\Facades\Http;

/**
 * Volania do Redmine firmy. Adresu zadáva správca firmy, a tú si na verejnom
 * serveri môže založiť ktokoľvek. Do vnútornej siete preto pustí len adresy,
 * ktoré povolil správca servera.
 */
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
            // Presmerovanie by mohlo poslať kľúč na iný server.
            ->withOptions(['allow_redirects' => false, 'curl' => array_filter([CURLOPT_RESOLVE => self::pin($base)])])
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

    /** Adresa bez zbytočností, null ak na Redmine ukazovať nemôže. */
    public static function normalize(string $url): ?string
    {
        $parts = parse_url(trim($url)) ?: [];
        if (! in_array($parts['scheme'] ?? '', ['http', 'https'], true) || ($parts['host'] ?? '') === ''
            || array_diff_key($parts, array_flip(['scheme', 'host', 'port', 'path'])) !== []) {
            return null;
        }

        return self::origin($url).rtrim($parts['path'] ?? '', '/');
    }

    /**
     * Preloží názov na IP a overí ju. Spojenie potom ide presne na ňu, aby sa
     * odpoveď DNS nedala medzi overením a volaním vymeniť.
     *
     * @return list<string>
     */
    public static function pin(string $base): array
    {
        $parts = parse_url($base);
        $host = strtolower($parts['host']);
        $port = $parts['port'] ?? ($parts['scheme'] === 'https' ? 443 : 80);
        $literal = trim($host, '[]');
        $ip = filter_var($literal, FILTER_VALIDATE_IP)
            ? $literal
            : (gethostbynamel($host) ?: array_column(@dns_get_record($host, DNS_AAAA) ?: [], 'ipv6'))[0] ?? null;
        if ($ip === null) {
            throw new DomainException('Adresa Redmine sa nedá nájsť.');
        }
        if (! filter_var($ip, FILTER_VALIDATE_IP, FILTER_FLAG_GLOBAL_RANGE)
            && ! in_array(self::origin($base), Setting::internalRedmines(), true)) {
            throw new InternalAddress;
        }

        return $ip === $literal ? [] : ["$host:$port:".(str_contains($ip, ':') ? "[$ip]" : $ip)];
    }

    /** Server a port, na ktoré sa vzťahuje povolenie. */
    public static function origin(string $url): string
    {
        $parts = parse_url(trim($url));

        return strtolower("{$parts['scheme']}://{$parts['host']}").(isset($parts['port']) ? ":{$parts['port']}" : '');
    }
}
