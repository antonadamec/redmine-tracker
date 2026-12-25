<x-layout title="Prihlásenie">
    <section class="card">
        <h1>Prihlásenie</h1>
        <form method="post">
            @csrf
            <x-field name="email" type="email" label="E-mail" autocomplete="username" autofocus/>
            <x-field name="password" type="password" label="Heslo" autocomplete="current-password"/>
            <label class="check"><input type="checkbox" name="remember" value="1" @checked(old('remember'))> <span>Zostať prihlásený na tomto počítači</span></label>
            <button>Prihlásiť sa</button>
        </form>
        <p class="foot">
            @if($registration)
                Nemáte konto? <a href="{{ route('register') }}">Zaregistrujte sa</a>.
            @else
                Máte kľúč firmy? <a href="{{ route('register') }}">Vytvorte si konto</a>.
            @endif
            Ak ste zabudli heslo, nový odkaz vám dá správca vašej firmy.
        </p>
    </section>
</x-layout>
