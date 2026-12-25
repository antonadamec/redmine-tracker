<?php

namespace App\Http\Controllers\Admin;

use App\Models\Company;
use App\Support\Code;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\View\View;

class CompanyController
{
    public function home(Request $request): RedirectResponse
    {
        $user = $request->user();
        $company = $user->administeredCompanies()->first();
        abort_unless($company || $user->server_admin, 403);

        return $company
            ? redirect()->route('admin.members', $company)
            : redirect()->route('admin.server');
    }

    public function edit(Company $company): View
    {
        return view('admin.settings', ['company' => $company]);
    }

    public function update(Request $request, Company $company): RedirectResponse
    {
        $data = $request->validate([
            'company' => ['required', 'string', 'max:255'],
            'redmine_url' => ['nullable', 'string', 'url:http,https', 'max:500'],
        ]);
        $company->update(['name' => $data['company'], 'redmine_url' => $data['redmine_url'] ?? null]);

        return back()->with('status', 'Nastavenia sú uložené.');
    }

    public function rotateKey(Company $company): RedirectResponse
    {
        $company->forceFill(['key' => Code::generate()])->save();

        return back()->with('status', 'Firma má nový kľúč. Starý už neplatí, na pripojených ľuďoch sa nič nemení.');
    }
}
