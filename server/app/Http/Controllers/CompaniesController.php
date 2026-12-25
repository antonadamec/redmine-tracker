<?php

namespace App\Http\Controllers;

use App\Enums\MembershipStatus;
use App\Enums\Role;
use App\Models\Company;
use App\Models\Membership;
use App\Models\User;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\View\View;

/** Firmy prihláseného človeka. */
class CompaniesController
{
    public const UNKNOWN_KEY = 'Firmu s týmto kľúčom sme nenašli.';

    public function index(Request $request): View
    {
        return view('companies', [
            'only' => $request->user()->only !== null,
            'memberships' => $request->user()->memberships()->with('company')->get()
                ->sortBy('company.name'),
        ]);
    }

    public function store(Request $request): RedirectResponse
    {
        $data = $request->validateWithBag('found', ['company' => ['required', 'string', 'max:255']]);
        $company = Company::found($data['company'], $request->user());

        return redirect()->route('admin.settings', $company)
            ->with('status', 'Firma je založená. Doplňte adresu Redmine a potom pozvite zamestnancov.');
    }

    public function join(Request $request): RedirectResponse
    {
        $data = $request->validate(['key' => ['required', 'string', 'max:50']]);
        $company = Company::byKey($data['key']);
        if (! $company) {
            return back()->withInput()->withErrors(['key' => self::UNKNOWN_KEY]);
        }
        $membership = self::request($company, $request->user());

        return redirect()->route('companies')->with('status', $membership->wasRecentlyCreated
            ? "Žiadosť o pripojenie k firme {$company->name} čaká na jej správcu."
            : "Vo firme {$company->name} už ste, stav: {$membership->status->label()}.");
    }

    /** Kľúč pozná viac ľudí, preto sám prístup nedáva. */
    public static function request(Company $company, User $user): Membership
    {
        return $company->memberships()->firstOrCreate(['user_id' => $user->id], [
            'role' => Role::Employee,
            'status' => MembershipStatus::Pending,
        ]);
    }
}
