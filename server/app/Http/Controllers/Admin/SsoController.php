<?php

namespace App\Http\Controllers\Admin;

use App\Models\Company;
use App\Models\Device;
use App\Support\Address;
use App\Support\InternalAddress;
use App\Support\OpenId;
use App\Support\Setting;
use DomainException;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

/** Firemné prihlásenie: Microsoft, Google alebo vlastný poskytovateľ. */
class SsoController
{
    public function edit(Company $company): View
    {
        // Adresu treba zapísať u poskytovateľa skôr, než sa tu niečo uloží.
        if ($company->slug === null) {
            $company->giveSlug();
            $company->save();
        }

        return view('admin.sso', ['company' => $company, 'sso' => $company->sso]);
    }

    public function update(Request $request, Company $company): RedirectResponse
    {
        $type = $request->validate(['type' => ['required', Rule::in([OpenId::MICROSOFT, OpenId::GOOGLE, OpenId::CUSTOM])]])['type'];
        $validator = Validator::make($request->all(), [
            'client_id' => ['required', 'string', 'max:255'],
            'client_secret' => ['nullable', 'string', 'max:1000'],
            'auto' => ['boolean'],
            ...match ($type) {
                OpenId::MICROSOFT => ['tenant' => ['required', 'string', 'max:255', 'regex:/^[A-Za-z0-9.-]+$/D', Rule::notIn(['common', 'organizations', 'consumers'])]],
                OpenId::GOOGLE => ['domains' => ['required', 'string', 'max:1000']],
                OpenId::CUSTOM => ['label' => ['required', 'string', 'max:40'], 'issuer' => ['required', 'string', 'max:500']],
            },
        ]);
        $fail = fn ($errors) => back()->withErrors($errors, $type)->withInput($request->except('client_secret'));
        if ($validator->fails()) {
            return $fail($validator);
        }
        $data = $validator->validated();
        $config = [
            'type' => $type,
            'client_id' => $data['client_id'],
            'auto' => (bool) ($data['auto'] ?? false),
        ];
        $address = match ($type) {
            OpenId::MICROSOFT => 'tenant',
            OpenId::GOOGLE => 'domains',
            OpenId::CUSTOM => 'issuer',
        };
        try {
            $config += match ($type) {
                OpenId::MICROSOFT => ['tenant' => $data['tenant'], 'issuer' => OpenId::microsoftIssuer($data['tenant'])],
                OpenId::GOOGLE => ['domains' => $this->domains($data['domains']), 'issuer' => OpenId::googleIssuer()],
                OpenId::CUSTOM => ['label' => $data['label'], 'issuer' => $this->customIssuer($request, $data['issuer'])],
            };
        } catch (DomainException $e) {
            return $fail([$address => $e->getMessage()]);
        }

        $before = $company->sso;
        $same = $before && $before['issuer'] === $config['issuer'] && $before['client_id'] === $config['client_id'];
        // Uložený tajný kľúč nesmie odísť inému poskytovateľovi.
        $config['client_secret'] = $data['client_secret'] ?? ($same ? $before['client_secret'] : null);
        if ($config['client_secret'] === null) {
            return $fail(['client_secret' => 'Zadajte tajný kľúč aplikácie.']);
        }
        $company->forceFill(['sso' => $config])->save();
        if ($before && $before['issuer'] !== $config['issuer']) {
            $this->signOutDevices($company);
        }

        return back()->with('status', 'Firemné prihlásenie je uložené. Teraz ho vyskúšajte.');
    }

    public function destroy(Company $company): RedirectResponse
    {
        $company->forceFill(['sso' => null])->save();
        $this->signOutDevices($company);

        return back()->with('status', 'Firemné prihlásenie je vypnuté. Kto nemá heslo, tomu ho nastavíte odkazom v zozname zamestnancov.');
    }

    private function signOutDevices(Company $company): void
    {
        Device::where('company_id', $company->id)->delete();
    }

    /** @return list<string> */
    private function domains(string $input): array
    {
        $domains = preg_split('/[\s,;]+/', mb_strtolower($input), flags: PREG_SPLIT_NO_EMPTY);
        foreach ($domains as $domain) {
            if (! preg_match('/^[a-z0-9-]+(\.[a-z0-9-]+)+$/D', $domain)) {
                throw new DomainException("Doména {$domain} nie je správna.");
            }
        }

        return $domains ?: throw new DomainException('Zadajte doménu firmy.');
    }

    private function customIssuer(Request $request, string $input): string
    {
        // Ľudia často skopírujú celú adresu dokumentu.
        $url = Address::normalize(preg_replace('#/\.well-known/openid-configuration/?$#D', '', trim($input)));
        if ($url === null) {
            throw new DomainException('Zadajte len adresu, bez mena, hesla a parametrov.');
        }
        try {
            return OpenId::customIssuer($url);
        } catch (InternalAddress $e) {
            // Správca servera svoju sieť pozná, jeho uloženie platí ako povolenie.
            if (! $request->user()->administersServer()) {
                throw $e;
            }
            Setting::allowInternalAddresses([...Setting::internalAddresses(), Address::origin($url)]);

            return OpenId::customIssuer($url);
        }
    }
}
