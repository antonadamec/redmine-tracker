<x-layout title="Moje konto" wide>
    <h1>Moje konto</h1>
    @if(session('recovery_codes'))
        <section class="card">
            <h2>Záložné kódy</h2>
            <p>Uložte si ich mimo telefónu. Každý sa dá použiť raz namiesto kódu z aplikácie. Znova sa už neukážu.</p>
            <ul class="codes">@foreach(session('recovery_codes') as $code)<li>{{ $code }}</li>@endforeach</ul>
        </section>
    @endif
    <div class="columns">
        <section class="card">
            <h2>Údaje</h2>
            <form method="post" action="{{ route('account') }}">
                @csrf @method('put')
                <x-field name="name" label="Meno" :value="$user->name" autocomplete="name"/>
                <p class="muted">Prihlasujete sa ako {{ $user->email }}.</p>
                <button class="secondary">Uložiť meno</button>
            </form>
        </section>
        <section class="card">
            <h2>Heslo</h2>
            <form method="post" action="{{ route('account.password') }}">
                @csrf @method('put')
                <x-field bag="password" name="current_password" type="password" label="Súčasné heslo" autocomplete="current-password"/>
                <x-new-password bag="password" label="Nové heslo"/>
                <button class="secondary">Zmeniť heslo</button>
            </form>
        </section>
        <section class="card" id="overenie">
            <h2>Dvojfázové overenie</h2>
            @if($qr)
                <p>Načítajte obrázok v aplikácii Microsoft Authenticator, Google Authenticator alebo inej a opíšte z nej kód.</p>
                <div class="qr">{!! $qr !!}</div>
                <p class="muted">Ak sa načítať nedá, zadajte v aplikácii tento kľúč:<br><code>{{ implode(' ', str_split($user->two_factor_secret, 4)) }}</code></p>
                <form method="post" action="{{ route('account.two-factor') }}">
                    @csrf @method('put')
                    <x-field name="code" label="Kód z aplikácie" class="code" inputmode="numeric" autocomplete="one-time-code" maxlength="50"/>
                    <button>Zapnúť</button>
                </form>
            @else
                <p>{{ $user->hasTwoFactor()
                    ? 'Je zapnuté. Pri prihlásení treba okrem hesla aj kód z telefónu.'
                    : 'Pri prihlásení bude treba okrem hesla aj kód z aplikácie v telefóne, napríklad Microsoft Authenticator.' }}</p>
                <form method="post" action="{{ route('account.two-factor') }}">
                    @csrf
                    @if($user->hasTwoFactor()) @method('delete') @endif
                    <x-field bag="twoFactor" name="current_password" type="password" label="Vaše heslo" autocomplete="current-password"/>
                    <button class="secondary">{{ $user->hasTwoFactor() ? 'Vypnúť' : 'Nastaviť' }}</button>
                </form>
            @endif
        </section>
    </div>
    <section class="card">
        <h2>Prihlásené appky</h2>
        @if($devices->isEmpty())
            <p>Zatiaľ žiadna. V appke pre Windows zadajte v Nastaveniach adresu <strong>{{ url('/') }}</strong>.</p>
        @else
            <ul class="list plain">
                @foreach($devices as $device)
                    <li>
                        <div><strong>{{ $device->name }}</strong><span class="muted">Naposledy {{ $device->last_used_at->timezone('Europe/Bratislava')->format('j. n. Y H:i') }}</span></div>
                        <form method="post" action="{{ route('account.device', $device) }}">@csrf @method('delete')<button class="secondary">Odhlásiť</button></form>
                    </li>
                @endforeach
            </ul>
        @endif
    </section>
</x-layout>
