<x-layout title="Overenie">
    <section class="card">
        <h1>Dvojfázové overenie</h1>
        <p>Zadajte šesťmiestny kód z aplikácie v telefóne. Ak telefón nemáte, použite záložný kód.</p>
        <form method="post">
            @csrf
            <x-field name="code" label="Kód" class="code" autocomplete="one-time-code" autofocus maxlength="50"/>
            <button>Overiť</button>
        </form>
        <p class="foot">Ak nemáte telefón ani záložný kód, overenie vám vypne správca vašej firmy.</p>
    </section>
</x-layout>
