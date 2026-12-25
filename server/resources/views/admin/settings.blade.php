<x-admin title="Nastavenia firmy" :company="$company">
    <div class="columns">
        <section class="card">
            <h2>Firma</h2>
            <form method="post">
                @csrf @method('put')
                <x-field name="company" label="Názov firmy" :value="$company->name" autocomplete="organization"/>
                <x-field name="redmine_url" type="url" label="Adresa Redmine" :value="$company->redmine_url" :required="false" maxlength="500" placeholder="https://redmine.priklad.sk" hint="Zamestnanci ju potom nebudú zadávať, každý doplní len svoj API kľúč."/>
                <button>Uložiť</button>
            </form>
        </section>
        <section class="card">
            <h2>Kľúč firmy</h2>
            <p>Slúži na žiadosť o pripojenie. Prístup sám nedáva.</p>
            <x-copy :value="$company->key" label="Kľúč firmy"/>
            <details>
                <summary>Vymeniť kľúč</summary>
                <p>Starý kľúč prestane platiť. Ľudia, ktorí už vo firme sú, ostanú pripojení.</p>
                <form method="post" action="{{ route('admin.key', $company) }}">@csrf<button class="secondary">Vytvoriť nový kľúč</button></form>
            </details>
        </section>
    </div>
    <section class="card" id="firebase">
        <h2>Okamžité zmeny cez Firebase</h2>
        @if($company->firebase)
            <p>Firma používa databázu <strong>{{ $company->firebase['url'] }}</strong>.</p>
            <p class="muted">Ide cez ňu len oznam, že sa niečo zmenilo. Záznamy a kľúče ostávajú na serveri.</p>
            <form method="post" action="{{ route('admin.firebase', $company) }}">@csrf @method('delete')<button class="secondary">Odpojiť Firebase</button></form>
        @else
            <p>Nie je potrebný. Zmeny medzi zariadeniami oznamuje priamo tento server. Firebase použite, ak vaša sieť dlhé spojenia so serverom prerušuje.</p>
            <details @if($errors->firebase->any()) open @endif>
                <summary>Pripojiť Firebase</summary>
                <ol>
                    <li>V <a href="https://console.firebase.google.com/" target="_blank" rel="noopener">konzole Firebase</a> otvorte projekt firmy, alebo založte nový.</li>
                    <li>V časti Realtime Database vytvorte databázu a na karte Rules vložte tieto pravidlá:<pre>{{ $rules }}</pre></li>
                    <li>V časti Authentication stlačte Get started. Účty zakladať netreba.</li>
                    <li>V nastaveniach projektu na karte General pridajte webovú appku a skopírujte apiKey.</li>
                    <li>Na karte Service accounts stlačte Generate new private key a stiahnutý súbor vyberte nižšie.</li>
                </ol>
                <form method="post" action="{{ route('admin.firebase', $company) }}" enctype="multipart/form-data">
                    @csrf @method('put')
                    <x-field bag="firebase" name="url" label="Adresa databázy" maxlength="500" placeholder="https://….firebasedatabase.app" autocomplete="off"/>
                    <x-field bag="firebase" name="api_key" label="Web API kľúč (apiKey)" maxlength="200" autocomplete="off"/>
                    <x-field bag="firebase" name="account" type="file" label="Súbor servisného konta" accept=".json,application/json" hint="Uloží sa na serveri zašifrovaný."/>
                    <button>Vyskúšať a pripojiť</button>
                </form>
            </details>
        @endif
    </section>
</x-admin>
