<x-layout title="Inštalácia">
    <section class="card">
        <p class="step">Krok 2 z 2</p>
        <h1>Vaše konto a firma</h1>
        <p>Budete správcom servera aj svojej firmy.</p>
        <form method="post">
            @csrf
            <x-field name="name" label="Vaše meno" autocomplete="name" autofocus/>
            <x-field name="email" type="email" label="E-mail" autocomplete="username"/>
            <x-new-password/>
            <x-field name="company" label="Názov firmy" autocomplete="organization"/>
            <label class="check"><input type="checkbox" name="registration" value="1" @checked(old('_token') ? old('registration') : true)>
                <span>Ktokoľvek si tu môže zaregistrovať vlastnú firmu<small>Každá firma je oddelená. Zmeniť sa to dá aj neskôr.</small></span></label>
            <button>Dokončiť</button>
        </form>
    </section>
</x-layout>
