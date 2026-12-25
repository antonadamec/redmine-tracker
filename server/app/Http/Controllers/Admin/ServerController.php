<?php

namespace App\Http\Controllers\Admin;

use App\Enums\MembershipStatus;
use App\Models\Company;
use App\Support\Address;
use App\Support\Setting;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

/** Správca servera vidí zoznam firiem, dovnútra cudzej firmy sa nedostane. */
class ServerController
{
    public function edit(): View
    {
        return view('admin.server', [
            'internal' => Setting::internalAddresses(),
            'registration' => Setting::registrationAllowed(),
            'loginCompany' => Setting::loginCompany(),
            'companies' => Company::withCount(['memberships as members' => fn ($query) => $query
                ->where('status', MembershipStatus::Active)])->orderBy('name')->get(),
        ]);
    }

    public function update(Request $request): RedirectResponse
    {
        $data = $request->validate(['login_company' => ['nullable', 'integer',
            Rule::exists('companies', 'id')->whereNotNull('sso')]]);
        Setting::allowRegistration($request->boolean('registration'));
        Setting::offerLogin(isset($data['login_company']) ? (int) $data['login_company'] : null);

        return back()->with('status', 'Nastavenia servera sú uložené.');
    }

    public function internal(Request $request): RedirectResponse
    {
        $input = $request->validate(['internal' => ['nullable', 'string', 'max:5000']])['internal'] ?? '';
        $origins = [];
        foreach (preg_split('/\s+/', $input, flags: PREG_SPLIT_NO_EMPTY) as $line) {
            if (Address::normalize($line) === null) {
                return back()->withInput()->withErrors(['internal' => "Adresa {$line} nie je správna."]);
            }
            $origins[] = Address::origin($line);
        }
        Setting::allowInternalAddresses($origins);

        return back()->with('status', 'Povolené adresy sú uložené.');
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
