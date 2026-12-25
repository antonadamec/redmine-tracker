<?php

namespace App\Http\Controllers\Admin;

use App\Enums\MembershipStatus;
use App\Models\Company;
use App\Support\Setting;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\View\View;

/** Správca servera vidí zoznam firiem, dovnútra cudzej firmy sa nedostane. */
class ServerController
{
    public function edit(): View
    {
        return view('admin.server', [
            'registration' => Setting::registrationAllowed(),
            'companies' => Company::withCount(['memberships as members' => fn ($query) => $query
                ->where('status', MembershipStatus::Active)])->orderBy('name')->get(),
        ]);
    }

    public function update(Request $request): RedirectResponse
    {
        Setting::allowRegistration($request->boolean('registration'));

        return back()->with('status', 'Nastavenia servera sú uložené.');
    }

    public function access(Request $request, Company $company): RedirectResponse
    {
        $active = (bool) $request->validate(['active' => ['required', 'boolean']])['active'];
        $company->forceFill(['active' => $active])->save();

        return back()->with('status', $active
            ? "Firma {$company->name} má znova prístup."
            : "Firme {$company->name} ste pozastavili prístup.");
    }
}
