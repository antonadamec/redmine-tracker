<x-layout title="Prihlásenie">
    <section class="card">
        <h1>Prihlásenie</h1>
        @if($companies->isNotEmpty())
            <div class="stack">
                @foreach($companies as $company)
                    <a class="button" href="{{ route('sso.start', $company->slug) }}">{{ $company->name }}: pokračovať cez {{ $company->ssoLabel() }}</a>
                @endforeach
            </div>
            <p class="or">alebo e-mailom a heslom</p>
        @endif
        <form method="post">
            @csrf
            <x-field name="email" type="email" label="E-mail" autocomplete="username" autofocus/>
            <x-field name="password" type="password" label="Heslo" autocomplete="current-password"/>
            <label class="check"><input type="checkbox" name="remember" value="1" @checked(old('remember'))> <span>Zostať prihlásený na tomto počítači</span></label>
            <button @class(['secondary' => $companies->isNotEmpty()])>Prihlásiť sa</button>
        </form>
        <details @if($unknown) open @endif>
            <summary>{{ $companies->isEmpty() ? 'Prihlásiť sa firemným kontom' : 'Firemné konto inej firmy' }}</summary>
            <form method="get" action="{{ route('login') }}">
                <div class="field">
                    <label for="firma">Skratka firmy</label>
                    <input id="firma" name="firma" value="{{ request()->string('firma') }}" required maxlength="60" autocomplete="organization" autocapitalize="none" spellcheck="false" aria-describedby="firma-help">
                    <p @class(['help', 'error' => $unknown]) id="firma-help">{{ $unknown ? 'Takúto firmu s firemným prihlásením sme nenašli.' : 'Povie vám ju správca firmy.' }}</p>
                </div>
                <button class="secondary">Pokračovať</button>
            </form>
        </details>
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
