<x-layout title="Registrácia">
    <section class="card">
        <h1>Registrácia</h1>
        @if($registration)
            <nav class="tabs">
                <a href="{{ route('register') }}" @if(! $join) aria-current="page" @endif>Nová firma</a>
                <a href="{{ route('register', ['kluc' => 1]) }}" @if($join) aria-current="page" @endif>Mám kľúč firmy</a>
            </nav>
        @endif
        <form method="post">
            @csrf
            <input type="hidden" name="mode" value="{{ $join ? 'join' : 'found' }}">
            @if($join)
                <x-field name="key" label="Kľúč firmy" class="code" placeholder="XXXX-XXXX-XXXX" autocomplete="off" spellcheck="false" maxlength="50" hint="Dostanete ho od správcu firmy. Ten potom vaše pripojenie schváli."/>
            @else
                <x-field name="company" label="Názov firmy" autocomplete="organization" hint="Vznikne pre ňu oddelené prostredie a vy budete jej správcom."/>
            @endif
            <x-field name="name" label="Vaše meno" autocomplete="name"/>
            <x-field name="email" type="email" label="E-mail" autocomplete="username"/>
            <x-new-password/>
            <button>Zaregistrovať sa</button>
        </form>
        <p class="foot">Už máte konto? <a href="{{ route('login') }}">Prihláste sa</a>, ďalšiu firmu pridáte po prihlásení.</p>
    </section>
</x-layout>
