<x-layout title="Inštalácia">
    <section class="card">
        <p class="step">Krok 1 z 2</p>
        <h1>Nastavenie servera</h1>
        <p>Zadajte jednorazový kód, ktorý server vypísal do konzoly. Overí sa tým, že server patrí vám.</p>
        <form method="post">
            @csrf
            <x-field name="code" label="Inštalačný kód" class="code" placeholder="XXXX-XXXX-XXXX" autocomplete="off" autocapitalize="characters" spellcheck="false" autofocus maxlength="50"/>
            <button>Pokračovať</button>
        </form>
        <details>
            <summary>Kde kód nájdem</summary>
            <p>Vypíše ho tento príkaz. Ak predošlý kód už neplatí, vytvorí nový.</p>
            <pre>docker compose exec app php artisan tracker:kod</pre>
        </details>
    </section>
</x-layout>
