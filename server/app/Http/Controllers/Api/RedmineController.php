<?php

namespace App\Http\Controllers\Api;

use App\Models\Membership;
use App\Support\Redmine;
use DomainException;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Request;
use Illuminate\Http\Response;

/**
 * Redmine cez server. Kľúč je na serveri zašifrovaný a do appiek sa nevracia,
 * každý človek volá len so svojím.
 */
class RedmineController
{
    public function connect(Request $request, Membership $membership): array
    {
        $key = trim($request->validate(['key' => ['required', 'string', 'max:200', 'regex:/^[\x21-\x7e]+$/D']])['key']);
        $url = $membership->company->redmine_url;
        abort_if($url === null, 422, 'Správca firmy ešte nenastavil adresu Redmine.');
        try {
            $name = Redmine::userOf($url, $key);
        } catch (DomainException $e) {
            abort(422, $e->getMessage());
        }
        $membership->forceFill(['redmine_key' => $key])->save();

        return ['name' => $name];
    }

    public function disconnect(Membership $membership): Response
    {
        $membership->forceFill(['redmine_key' => null])->save();

        return response()->noContent();
    }

    public function forward(Request $request, Membership $membership, string $path): Response
    {
        abort_unless(Redmine::allowed($request->method(), $path), 404);
        $url = $membership->company->redmine_url;
        abort_if($url === null || $membership->redmine_key === null, 409, 'Zadajte svoj API kľúč z Redmine.');
        try {
            $response = Redmine::call($url, $membership->redmine_key, $request->method(), $path,
                $request->query(), $request->isMethod('post') ? $request->getContent() : null);
        } catch (ConnectionException) {
            // Pri zápise nie je isté, či ho Redmine nestihol urobiť.
            abort(504, 'Redmine neodpovedal.');
        } catch (DomainException $e) {
            abort(502, $e->getMessage());
        }

        // Podľa hlavičky appka odlíši chybu z Redmine od chyby servera.
        return response($response->body(), $response->status())->withHeaders([
            'Content-Type' => 'application/json',
            'X-Redmine-Response' => '1',
        ]);
    }
}
