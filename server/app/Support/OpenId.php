<?php

namespace App\Support;

use DomainException;
use Firebase\JWT\JWK;
use Firebase\JWT\JWT;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Client\PendingRequest;
use Illuminate\Http\Client\Response;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Throwable;

/**
 * Prihlásenie cez OpenID Connect: Microsoft, Google alebo vlastný poskytovateľ.
 * Všetky chyby sú DomainException s vetou pre človeka.
 */
class OpenId
{
    public const MICROSOFT = 'microsoft';

    public const GOOGLE = 'google';

    public const CUSTOM = 'custom';

    private const GOOGLE_ISSUER = 'https://accounts.google.com';

    /** Súkromné kontá Microsoft, tie žiadnej firme nepatria. */
    private const MICROSOFT_PERSONAL = '9188040d-6c67-4c5b-b112-36a304b66dad';

    /** @param  array{type: string, issuer: string, client_id: string, client_secret: string, domains?: list<string>}  $config */
    public function __construct(private array $config) {}

    /** Presná adresa vydavateľa pre nájomcu Microsoft, zadaného číslom alebo doménou. */
    public static function microsoftIssuer(string $tenant): string
    {
        $issuer = self::document("https://login.microsoftonline.com/$tenant/v2.0", [])['issuer'];
        if (! preg_match('#^https://login\.microsoftonline\.com/([0-9a-f-]{36})/v2\.0$#D', $issuer, $match)
            || $match[1] === self::MICROSOFT_PERSONAL) {
            throw new DomainException('Zadajte ID alebo doménu nájomcu svojej firmy.');
        }

        return $issuer;
    }

    public static function googleIssuer(): string
    {
        return self::GOOGLE_ISSUER;
    }

    /** Overí vlastného poskytovateľa a vráti jeho adresu presne tak, ako ju píše do tokenov. */
    public static function customIssuer(string $url): string
    {
        $document = self::document($url, self::options($url));
        if (rtrim($document['issuer'], '/') !== $url) {
            throw new DomainException("Poskytovateľ sa hlási pod inou adresou: {$document['issuer']}");
        }
        foreach (['authorization_endpoint', 'token_endpoint', 'jwks_uri'] as $name) {
            self::options($document[$name]);
        }

        return $document['issuer'];
    }

    public function authorizationUrl(string $redirect, string $state, string $nonce, string $verifier): string
    {
        $endpoint = $this->discover()['authorization_endpoint'];
        $query = http_build_query([
            'response_type' => 'code',
            'client_id' => $this->config['client_id'],
            'redirect_uri' => $redirect,
            'scope' => 'openid email profile',
            'state' => $state,
            'nonce' => $nonce,
            'code_challenge' => rtrim(strtr(base64_encode(hash('sha256', $verifier, true)), '+/', '-_'), '='),
            'code_challenge_method' => 'S256',
            // Na spoločnom počítači nech sa neprihlási potichu ten predošlý.
            ...$this->config['type'] === self::CUSTOM ? [] : ['prompt' => 'select_account'],
            ...count($this->config['domains'] ?? []) === 1 ? ['hd' => $this->config['domains'][0]] : [],
        ], encoding_type: PHP_QUERY_RFC3986);

        return $endpoint.(str_contains($endpoint, '?') ? '&' : '?').$query;
    }

    /** @return array{subject: string, email: string, name: string} */
    public function person(string $code, string $redirect, string $nonce, string $verifier): array
    {
        $document = $this->discover();
        $form = ['grant_type' => 'authorization_code', 'code' => $code,
            'redirect_uri' => $redirect, 'code_verifier' => $verifier];
        $request = $this->http($document['token_endpoint'])->asForm();
        // Bez zoznamu platí podľa normy hlavička.
        if (in_array('client_secret_post', $document['token_endpoint_auth_methods_supported'] ?? [], true)) {
            $form += ['client_id' => $this->config['client_id'], 'client_secret' => $this->config['client_secret']];
        } else {
            $request->withBasicAuth(rawurlencode($this->config['client_id']), rawurlencode($this->config['client_secret']));
        }
        $tokens = self::send(fn () => $request->post($document['token_endpoint'], $form));
        if ($tokens->failed() || ! is_string($tokens->json('id_token'))) {
            throw new DomainException($tokens->json('error') === 'invalid_client'
                ? 'Poskytovateľ neprijal tajný kľúč aplikácie. Správca firmy ho musí skontrolovať, možno vypršal.'
                : 'Poskytovateľ prihlásenie nepotvrdil. Skúste to znova.');
        }

        $claims = $this->verify($tokens->json('id_token'), $nonce, $document['jwks_uri']);
        if (! isset($claims['email']) && $this->config['type'] === self::CUSTOM
            && isset($document['userinfo_endpoint']) && is_string($tokens->json('access_token'))) {
            $info = self::send(fn () => $this->http($document['userinfo_endpoint'])
                ->withToken($tokens->json('access_token'))->get($document['userinfo_endpoint']))->json();
            if (is_array($info) && ($info['sub'] ?? null) === $claims['sub']) {
                $claims += $info;
            }
        }

        return $this->describe($claims);
    }

    private function verify(string $token, string $nonce, string $jwks): array
    {
        $keys = self::send(fn () => $this->http($jwks)->get($jwks))->json('keys');
        // Len verejné kľúče na podpis.
        $keys = array_values(array_filter(is_array($keys) ? $keys : [], fn ($key) => is_array($key)
            && in_array($key['kty'] ?? '', ['RSA', 'EC', 'OKP'], true) && ($key['use'] ?? 'sig') === 'sig'));
        try {
            JWT::$leeway = 60;
            $claims = (array) JWT::decode($token, JWK::parseKeySet(['keys' => $keys], 'RS256'));
        } catch (Throwable) {
            throw new DomainException('Odpoveď poskytovateľa sa nepodarilo overiť.');
        }
        $audience = (array) ($claims['aud'] ?? []);
        $issuers = [$this->config['issuer']];
        if ($this->config['type'] === self::GOOGLE) {
            // Google podľa svojej dokumentácie posiela oba tvary.
            $issuers[] = 'accounts.google.com';
        }
        $valid = in_array($claims['iss'] ?? null, $issuers, true)
            && in_array($this->config['client_id'], $audience, true)
            && ($claims['azp'] ?? $this->config['client_id']) === $this->config['client_id']
            && isset($claims['exp'])
            && is_string($claims['nonce'] ?? null) && hash_equals($nonce, $claims['nonce'])
            && is_string($claims['sub'] ?? null) && $claims['sub'] !== '';
        if (! $valid) {
            throw new DomainException('Odpoveď poskytovateľa nepatrí k tomuto prihláseniu. Skúste to znova.');
        }

        return $claims;
    }

    private function describe(array $claims): array
    {
        if ($this->config['type'] === self::GOOGLE
            && ! in_array(strtolower((string) ($claims['hd'] ?? '')), $this->config['domains'], true)) {
            throw new DomainException('Toto konto Google nepatrí do domény firmy.');
        }
        $email = $claims['email'] ?? $claims['preferred_username'] ?? $claims['upn'] ?? null;
        $email = is_string($email) ? mb_strtolower(trim($email)) : '';
        if (! filter_var($email, FILTER_VALIDATE_EMAIL) || strlen($email) > 255) {
            throw new DomainException('Poskytovateľ neposlal e-mail. Správca firmy ho musí v nastavení aplikácie povoliť.');
        }
        if (! filter_var($claims['email_verified'] ?? true, FILTER_VALIDATE_BOOL)) {
            throw new DomainException('Váš e-mail u poskytovateľa ešte nie je overený.');
        }
        $name = is_string($claims['name'] ?? null) ? trim($claims['name']) : '';

        return [
            // Microsoft mení „sub“ s každou registráciou aplikácie, „oid“ nie.
            'subject' => $this->config['type'] === self::MICROSOFT ? (string) ($claims['oid'] ?? $claims['sub']) : $claims['sub'],
            'email' => $email,
            'name' => mb_substr($name === '' ? $email : $name, 0, 255),
        ];
    }

    private function discover(): array
    {
        $issuer = $this->config['issuer'];
        $document = Cache::remember('openid|'.hash('sha256', $issuer), now()->addHour(), fn () => self::document(
            $issuer, $this->config['type'] === self::CUSTOM ? self::options($issuer) : []));
        if ($document['issuer'] !== $issuer) {
            throw new DomainException('Poskytovateľ zmenil svoju adresu. Správca firmy musí prihlásenie nastaviť znova.');
        }

        return $document;
    }

    private static function document(string $issuer, array $options): array
    {
        $response = self::send(fn () => self::client($options)->get(rtrim($issuer, '/').'/.well-known/openid-configuration'));
        $document = $response->successful() ? $response->json() : null;
        foreach (['issuer', 'authorization_endpoint', 'token_endpoint', 'jwks_uri'] as $name) {
            if (! is_string($document[$name] ?? null)) {
                throw new DomainException('Na tejto adrese nie je poskytovateľ prihlásenia OpenID Connect.');
            }
        }

        return $document;
    }

    /** Adresy Microsoftu a Googlu sú dané, vlastného poskytovateľa treba strážiť. */
    private function http(string $url): PendingRequest
    {
        return self::client($this->config['type'] === self::CUSTOM ? self::options($url) : []);
    }

    private static function client(array $options): PendingRequest
    {
        return Http::acceptJson()->withOptions($options + ['allow_redirects' => false])->connectTimeout(8)->timeout(15);
    }

    private static function options(string $url): array
    {
        $parts = parse_url($url) ?: [];
        if (! in_array($parts['scheme'] ?? '', ['http', 'https'], true) || ($parts['host'] ?? '') === '') {
            throw new DomainException('Poskytovateľ uvádza nesprávnu adresu.');
        }
        $options = Address::options($url);
        if ($parts['scheme'] !== 'https' && ! Address::allowedInternal($url)) {
            throw new DomainException('Adresa poskytovateľa musí začínať https.');
        }

        return $options;
    }

    private static function send(callable $request): Response
    {
        try {
            return $request();
        } catch (ConnectionException) {
            throw new DomainException('Poskytovateľ prihlásenia nie je zo servera dostupný.');
        }
    }
}
