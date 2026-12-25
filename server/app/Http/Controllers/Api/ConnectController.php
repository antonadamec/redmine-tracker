<?php

namespace App\Http\Controllers\Api;

use App\Models\Device;
use App\Models\DeviceRequest;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/** Prihlásenie appky. Človek ho potvrdí v prehliadači. */
class ConnectController
{
    public function start(Request $request): array
    {
        $name = $request->validate(['device' => ['required', 'string', 'max:100']])['device'];
        [$connect, $secret] = DeviceRequest::start($name);

        return [
            'secret' => $secret,
            'code' => $connect->code,
            'url' => route('connect', $connect->code),
            'minutes' => DeviceRequest::MINUTES,
        ];
    }

    /** 202 = ešte to nikto nepotvrdil. Token sa vydá raz. */
    public function token(Request $request): JsonResponse
    {
        $connect = DeviceRequest::bySecret($request->validate(['secret' => ['required', 'string', 'max:100']])['secret']);
        abort_unless((bool) $connect, 410, 'Prihlásenie vypršalo alebo ste ho odmietli.');
        if ($connect->user_id === null) {
            return response()->json(null, 202);
        }
        abort_unless(DeviceRequest::whereKey($connect->id)->delete() === 1, 410);

        return response()->json([
            'token' => Device::issue(User::findOrFail($connect->user_id), $connect->name, $connect->company_id),
        ]);
    }
}
