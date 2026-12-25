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
</x-admin>
