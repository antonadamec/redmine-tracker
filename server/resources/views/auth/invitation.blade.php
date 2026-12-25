<x-layout title="Pozvánka">
    <section class="card">
        @if(! $invitation)
            <h1>Pozvánka neplatí</h1>
            <p>Už sa použila, vypršala alebo ju správca zrušil. Požiadajte ho o novú.</p>
        @elseif(auth()->check())
            <h1>Pozvánka do firmy {{ $invitation->company->name }}</h1>
            <p>Pripojíte sa ako {{ auth()->user()->email }}. Vašich ostatných firiem sa to netýka.</p>
            <form method="post">@csrf<button>Pripojiť sa</button></form>
        @else
            <h1>Pozvánka do firmy {{ $invitation->company->name }}</h1>
            <p>Vytvorte si konto. Ak už konto máte, <a href="{{ route('invitation.login', $token) }}">prihláste sa</a> a pripojíte sa ním.</p>
            <form method="post">
                @csrf
                <x-field name="name" label="Vaše meno" autocomplete="name" autofocus/>
                <x-field name="email" type="email" label="E-mail" :value="$invitation->email" autocomplete="username"/>
                <x-new-password/>
                <button>Vytvoriť konto</button>
            </form>
        @endif
    </section>
</x-layout>
