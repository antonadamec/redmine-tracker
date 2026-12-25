<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\CompaniesController;
use App\Models\Company;
use App\Models\Device;
use App\Models\Membership;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\Auth;

class MeController
{
    public function show(Request $request): array
    {
        $user = $request->user();

        return [
            'user' => ['id' => $user->id, 'name' => $user->name, 'email' => $user->email],
            'companies' => $user->memberships()->with('company')->get()->sortBy('company.name')
                ->map(fn (Membership $membership) => [
                    'id' => $membership->company_id,
                    'name' => $membership->company->name,
                    // Bez prístupu sa ukáže len názov.
                    'active' => $membership->active(),
                    'pending' => $membership->pending(),
                    'admin' => $membership->isAdmin(),
                    'redmineUrl' => $membership->active() ? $membership->company->redmine_url : null,
                    'redmineKey' => $membership->active() && $membership->redmine_key !== null,
                ])->values(),
        ];
    }

    public function join(Request $request): array
    {
        $company = Company::byKey($request->validate(['key' => ['required', 'string', 'max:50']])['key']);
        abort_unless((bool) $company, 422, CompaniesController::UNKNOWN_KEY);
        CompaniesController::request($company, $request->user());

        return $this->show($request);
    }

    public function signOut(Request $request): Response
    {
        if ($request->bearerToken() !== null) {
            Device::byToken($request->bearerToken())?->delete();
        } else {
            Auth::guard('web')->logout();
            $request->session()->invalidate();
        }

        return response()->noContent();
    }
}
