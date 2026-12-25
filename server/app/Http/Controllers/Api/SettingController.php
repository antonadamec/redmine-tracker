<?php

namespace App\Http\Controllers\Api;

use App\Models\Membership;
use App\Support\Live;
use App\Support\MemberStore;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/** Neprítomnosti, pracovný fond a predvoľby. Významu hodnôt rozumie appka. */
class SettingController
{
    private const NAME = '/^(pref|fund|holiday|type|absence|favorite)-[A-Za-z0-9-]{1,80}$/D';

    public function __construct(private MemberStore $store) {}

    public function index(Membership $membership): JsonResponse
    {
        return response()->json((object) $this->store->settings($membership));
    }

    public function version(Membership $membership): array
    {
        return ['version' => $membership->settings_version];
    }

    public function update(Request $request, Membership $membership): array
    {
        $data = $request->validate([
            'device' => ['required', 'string', 'max:64'],
            'values' => ['required', 'array', 'max:2000'],
            'values.*' => ['array'],
        ]);
        foreach ($data['values'] as $name => $value) {
            abort_unless(preg_match(self::NAME, (string) $name) === 1
                && strlen(json_encode($value)) <= 8000, 422, 'Neplatné nastavenie.');
        }

        return ['version' => $this->store->putSettings($membership, $data['values'], $data['device'])];
    }

    public function live(Membership $membership, Live $live): array
    {
        return $live->access($membership);
    }
}
