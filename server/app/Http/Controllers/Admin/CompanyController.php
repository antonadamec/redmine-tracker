<?php

namespace App\Http\Controllers\Admin;

use App\Models\Company;
use App\Support\Address;
use App\Support\Code;
use App\Support\Firebase;
use App\Support\InternalAddress;
use App\Support\Setting;
use DomainException;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;
use Illuminate\View\View;

class CompanyController
{
    public function home(Request $request): RedirectResponse
    {
        $user = $request->user();
        $company = $user->administeredCompanies()->first();
        abort_unless($company || $user->administersServer(), 403);

        return $company
            ? redirect()->route('admin.members', $company)
            : redirect()->route('admin.server');
    }

    public function edit(Company $company): View
    {
        return view('admin.settings', ['company' => $company, 'rules' => Firebase::RULES]);
    }

    public function update(Request $request, Company $company): RedirectResponse
    {
        $data = $request->validate([
            'company' => ['required', 'string', 'max:255'],
            'redmine_url' => ['nullable', 'string', 'url:http,https', 'max:500'],
        ]);
        $url = isset($data['redmine_url']) ? $this->redmineUrl($request, $data['redmine_url']) : null;
        // Kľúče zamestnancov nesmú odísť na iný server, než pre ktorý ich zadali.
        $reset = $company->redmine_url !== null && $company->redmine_url !== $url;
        DB::transaction(function () use ($company, $data, $url, $reset) {
            $company->update(['name' => $data['company'], 'redmine_url' => $url]);
            if ($reset) {
                $company->memberships()->update(['redmine_key' => null]);
            }
        });

        return back()->with('status', 'Nastavenia sú uložené.'
            .($reset ? ' Adresa Redmine sa zmenila, každý musí svoj API kľúč zadať znova.' : ''));
    }

    private function redmineUrl(Request $request, string $input): string
    {
        $url = Address::normalize($input);
        if ($url === null) {
            throw ValidationException::withMessages(['redmine_url' => 'Zadajte len adresu, bez mena, hesla a parametrov.']);
        }
        try {
            Address::options($url);
        } catch (InternalAddress $e) {
            // Správca servera svoju sieť pozná, jeho uloženie platí ako povolenie.
            if (! $request->user()->administersServer()) {
                throw ValidationException::withMessages(['redmine_url' => $e->getMessage()]);
            }
            Setting::allowInternalAddresses([...Setting::internalAddresses(), Address::origin($url)]);
        } catch (DomainException) {
            // Nedostupné DNS uloženie nezastaví, overí sa až s kľúčom.
        }

        return $url;
    }

    public function firebase(Request $request, Company $company): RedirectResponse
    {
        $data = $request->validateWithBag('firebase', [
            'url' => ['required', 'string', 'max:500'],
            'api_key' => ['required', 'string', 'max:200', 'regex:/^[A-Za-z0-9_-]+$/D'],
            'account' => ['required', 'file', 'max:20'],
        ]);
        $account = json_decode($request->file('account')->get(), true);
        $url = Firebase::databaseUrl($data['url']);
        $errors = array_filter([
            'url' => $url === null ? 'Adresa má tvar https://….firebaseio.com alebo https://….firebasedatabase.app.' : null,
            'account' => is_string($account['client_email'] ?? null) && is_string($account['private_key'] ?? null)
                && openssl_pkey_get_private($account['private_key']) !== false
                ? null : 'Toto nie je súbor s kľúčom servisného konta.',
        ]);
        if ($errors === []) {
            $config = ['url' => $url, 'api_key' => $data['api_key'],
                'client_email' => $account['client_email'], 'private_key' => $account['private_key']];
            try {
                (new Firebase($config))->check();
            } catch (DomainException $e) {
                $errors = ['url' => $e->getMessage()];
            }
        }
        if ($errors !== []) {
            return back()->withInput($request->only('url', 'api_key'))->withErrors($errors, 'firebase');
        }
        $company->forceFill(['firebase' => $config])->save();

        return back()->with('status', 'Firebase je pripojený. Zmeny sa odteraz oznamujú cez neho.');
    }

    public function disconnectFirebase(Company $company): RedirectResponse
    {
        $company->forceFill(['firebase' => null])->save();

        return back()->with('status', 'Firebase je odpojený. Zmeny oznamuje priamo server.');
    }

    public function rotateKey(Company $company): RedirectResponse
    {
        $company->forceFill(['key' => Code::generate()])->save();

        return back()->with('status', 'Firma má nový kľúč. Starý už neplatí, na pripojených ľuďoch sa nič nemení.');
    }
}
