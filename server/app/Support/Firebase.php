<?php

namespace App\Support;

use App\Models\Company;
use App\Models\Membership;
use DomainException;
use Firebase\JWT\JWT;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Client\Response;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Crypt;
use Illuminate\Support\Facades\Http;

/**
 * Firebase Realtime Database firmy. Ide cez ňu len oznam, že sa niečo
 * zmenilo, záznamy ani kľúče nie. Server do nej zapisuje cez servisné konto
 * a zariadeniam vydáva prihlásenie, takže účty vo Firebase nikto nezakladá.
 */
class Firebase
{
    /** Pravidlá, ktoré treba vložiť do databázy. Zapisovať smie len server. */
    public const RULES = <<<'JSON'
    {
      "rules": {
        "users": {
          "$uid": {
            ".read": "auth != null && auth.uid === $uid"
          }
        }
      }
    }
    JSON;

    /** @param  array{url: string, api_key: string, client_email: string, private_key: string}  $config */
    public function __construct(private array $config) {}

    public static function of(Company $company): ?self
    {
        return $company->firebase ? new self($company->firebase) : null;
    }

    /** Adresa databázy, null ak nepatrí Firebase. */
    public static function databaseUrl(string $url): ?string
    {
        $parts = parse_url(trim($url));
        $host = strtolower($parts['host'] ?? '');

        return ($parts['scheme'] ?? '') === 'https'
            && preg_match('/^[a-z0-9.-]+\.(firebaseio\.com|firebasedatabase\.app)$/', $host)
            ? "https://$host" : null;
    }

    /** Vyskúša prístup servera aj Web API kľúč. */
    public function check(): void
    {
        $this->database('put', 'users/check/signal', ['at' => ['.sv' => 'timestamp']]);
        $this->database('delete', 'users/check');
        $response = $this->send(fn () => Http::timeout(10)->post(
            'https://identitytoolkit.googleapis.com/v1/accounts:signInWithCustomToken?key='.urlencode($this->config['api_key']),
            ['token' => $this->customToken('check'), 'returnSecureToken' => true],
        ));
        if ($response->failed()) {
            throw new DomainException('Web API kľúč nesedí, nepatrí k tomuto projektu, alebo v projekte nie je zapnuté Authentication.');
        }
    }

    public function signal(Membership $membership, string $device): void
    {
        $this->database('put', 'users/'.self::uid($membership).'/signal', [
            'by' => $device,
            'at' => ['.sv' => 'timestamp'],
        ]);
    }

    public function access(Membership $membership): array
    {
        return [
            'database' => $this->config['url'],
            'apiKey' => $this->config['api_key'],
            'token' => $this->customToken(self::uid($membership)),
            'path' => 'users/'.self::uid($membership).'/signal',
        ];
    }

    private static function uid(Membership $membership): string
    {
        return "tracker-{$membership->id}";
    }

    private function customToken(string $uid): string
    {
        return $this->sign([
            'iss' => $this->config['client_email'],
            'sub' => $this->config['client_email'],
            'aud' => 'https://identitytoolkit.googleapis.com/google.identity.identitytoolkit.v1.IdentityToolkit',
            'uid' => $uid,
        ]);
    }

    private function accessToken(): string
    {
        $key = 'firebase|'.hash('sha256', $this->config['client_email'].$this->config['private_key']);
        if ($cached = Cache::get($key)) {
            return Crypt::decryptString($cached);
        }
        $response = $this->send(fn () => Http::asForm()->timeout(10)->post('https://oauth2.googleapis.com/token', [
            'grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer',
            'assertion' => $this->sign([
                'iss' => $this->config['client_email'],
                'scope' => 'https://www.googleapis.com/auth/firebase.database https://www.googleapis.com/auth/userinfo.email',
                'aud' => 'https://oauth2.googleapis.com/token',
            ]),
        ]));
        $token = $response->json('access_token');
        if ($response->failed() || ! is_string($token)) {
            throw new DomainException('Google servisné konto neprijal. Stiahnite nový súbor s kľúčom.');
        }
        Cache::put($key, Crypt::encryptString($token), now()->addMinutes(50));

        return $token;
    }

    private function sign(array $claims): string
    {
        return JWT::encode($claims + ['iat' => time(), 'exp' => time() + 3600], $this->config['private_key'], 'RS256');
    }

    private function database(string $method, string $path, ?array $body = null): void
    {
        $response = $this->send(fn () => Http::withToken($this->accessToken())->timeout(10)
            ->{$method}("{$this->config['url']}/$path.json", $body ?? []));
        if ($response->failed()) {
            throw new DomainException($response->status() === 404
                ? 'Databáza na tejto adrese neexistuje.'
                : 'Databáza servisnému kontu nepovolila zápis. Patrí k tomu istému projektu?');
        }
    }

    private function send(callable $request): Response
    {
        try {
            return $request();
        } catch (ConnectionException) {
            throw new DomainException('Firebase nie je zo servera dostupný.');
        }
    }
}
