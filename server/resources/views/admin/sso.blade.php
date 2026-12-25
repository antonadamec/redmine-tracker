<x-admin title="Firemné prihlásenie" :company="$company">
    <section class="card">
        @if($sso)
            <p>Zamestnanci sa môžu prihlásiť cez <strong>{{ $company->ssoLabel() }}</strong>. Pošlite im tento odkaz, alebo skratku <strong>{{ $company->slug }}</strong>, ktorú zadajú na prihlasovacej stránke.</p>
            <x-copy :value="route('sso.start', $company->slug)" label="Odkaz na prihlásenie"/>
            <div class="actions">
                <a class="button" href="{{ route('sso.start', $company->slug) }}">Vyskúšať prihlásenie</a>
                <form method="post" action="{{ route('admin.sso', $company) }}">@csrf @method('delete')<button class="secondary">Vypnúť</button></form>
            </div>
        @else
            <p>Zamestnanci sa môžu prihlasovať kontom, ktoré už vo firme majú. Prihlásenie heslom ostane tiež.</p>
        @endif
        <p class="muted">Firemné konto otvorí vždy len túto firmu. Správu celého servera ani iné firmy cez neho nikto neuvidí. Komu tu pozastavíte prístup, ten sa už do firmy nedostane ani ním.</p>
    </section>
    <section class="card">
        <h2>Adresa pre poskytovateľa</h2>
        <p>Pri registrácii aplikácie ju zadajte ako adresu presmerovania (Redirect URI).</p>
        <x-copy :value="route('sso.callback', $company->slug)" label="Adresa presmerovania"/>
    </section>
    <x-sso-form type="microsoft" title="Microsoft" :$company :$sso>
        <ol>
            <li>V <a href="https://entra.microsoft.com/" target="_blank" rel="noopener">centre Microsoft Entra</a> otvorte App registrations a stlačte New registration.</li>
            <li>Vyberte kontá len z vašej organizácie (Single tenant only) a pre platformu Web zadajte adresu presmerovania.</li>
            <li>Z prehľadu aplikácie (Overview) skopírujte Directory (tenant) ID a Application (client) ID.</li>
            <li>V časti Certificates &amp; secrets vytvorte New client secret a skopírujte jeho Value. Zapíšte si, kedy vyprší.</li>
        </ol>
        <x-slot:fields>
            <x-field bag="microsoft" name="tenant" label="ID adresára (tenant ID)" :value="$sso['tenant'] ?? null" autocomplete="off" spellcheck="false" hint="Prihlásia sa len kontá z tohto adresára."/>
        </x-slot:fields>
    </x-sso-form>
    <x-sso-form type="google" title="Google" :$company :$sso>
        <ol>
            <li>V <a href="https://console.cloud.google.com/auth/clients" target="_blank" rel="noopener">konzole Google Cloud</a> vyberte projekt a v časti Google Auth Platform vyplňte údaje o aplikácii, typ Internal.</li>
            <li>V časti Clients stlačte Create client, vyberte typ Web application a do Authorized redirect URIs vložte adresu presmerovania.</li>
            <li>Skopírujte Client ID a Client secret.</li>
        </ol>
        <x-slot:fields>
            <x-field bag="google" name="domains" label="Doména firmy" :value="implode(', ', $sso['domains'] ?? [])" maxlength="1000" autocomplete="off" placeholder="priklad.sk" hint="Len kontá Google Workspace z tejto domény. Súkromný Gmail sa neprihlási."/>
        </x-slot:fields>
    </x-sso-form>
    <x-sso-form type="custom" title="Vlastný poskytovateľ (OpenID Connect)" :$company :$sso>
        <p>Napríklad Keycloak, Authentik, Okta alebo AD FS. Založte v ňom dôvernú webovú aplikáciu (authorization code) s rozsahmi openid, email a profile.</p>
        <x-slot:fields>
            <x-field bag="custom" name="label" label="Názov na tlačidle" :value="$sso['label'] ?? null" maxlength="40" autocomplete="off" placeholder="Keycloak"/>
            <x-field bag="custom" name="issuer" label="Adresa poskytovateľa (issuer)" :value="($sso['type'] ?? null) === 'custom' ? $sso['issuer'] : null" maxlength="500" autocomplete="off" spellcheck="false" placeholder="https://prihlasenie.priklad.sk/realms/firma"/>
        </x-slot:fields>
    </x-sso-form>
</x-admin>
