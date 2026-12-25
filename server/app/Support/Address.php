<?php

namespace App\Support;

use DomainException;

/**
 * Adresy, ktoré server volá za firmu. Zadáva ich správca firmy, a tú si na
 * verejnom serveri môže založiť ktokoľvek. Do vnútornej siete preto pustí len
 * adresy, ktoré povolil správca servera.
 */
class Address
{
    /** Adresa bez zbytočností, null ak na službu ukazovať nemôže. */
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
     * @return array<string, mixed> nastavenia pre Http::withOptions
     *
     * @throws DomainException
     */
    public static function options(string $url): array
    {
        $parts = parse_url($url);
        $host = strtolower($parts['host']);
        $port = $parts['port'] ?? ($parts['scheme'] === 'https' ? 443 : 80);
        $literal = trim($host, '[]');
        $ip = filter_var($literal, FILTER_VALIDATE_IP)
            ? $literal
            : (gethostbynamel($host) ?: array_column(@dns_get_record($host, DNS_AAAA) ?: [], 'ipv6'))[0] ?? null;
        if ($ip === null) {
            throw new DomainException("Adresa {$host} sa nedá nájsť.");
        }
        if (! filter_var($ip, FILTER_VALIDATE_IP, FILTER_FLAG_GLOBAL_RANGE) && ! self::allowedInternal($url)) {
            throw new InternalAddress;
        }

        return [
            // Presmerovanie by mohlo poslať kľúč na iný server.
            'allow_redirects' => false,
            'curl' => $ip === $literal ? [] : [
                CURLOPT_RESOLVE => ["$host:$port:".(str_contains($ip, ':') ? "[$ip]" : $ip)],
            ],
        ];
    }

    public static function allowedInternal(string $url): bool
    {
        return in_array(self::origin($url), Setting::internalAddresses(), true);
    }

    /** Server a port, na ktoré sa vzťahuje povolenie. */
    public static function origin(string $url): string
    {
        $parts = parse_url(trim($url));

        return strtolower("{$parts['scheme']}://{$parts['host']}").(isset($parts['port']) ? ":{$parts['port']}" : '');
    }
}
