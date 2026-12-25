<x-admin title="Zamestnanci" :company="$company">
    @if(session('link'))
        <section class="card">
            <h2>Odkaz pre zamestnanca</h2>
            <p>Pošlite mu ho sami, server e-maily neposiela. Platí raz, najviac {{ session('days') }} dní, a znova sa už neukáže.</p>
            <x-copy :value="session('link')" label="Odkaz"/>
        </section>
    @endif

    @if($pending->isNotEmpty())
        <h2>Čakajú na schválenie</h2>
        <ul class="list card">
            @foreach($pending as $membership)
                <li>
                    <div><strong>{{ $membership->user->name }}</strong><span class="muted">{{ $membership->user->email }}</span></div>
                    <div class="actions">
                        <form method="post" action="{{ route('admin.member', [$company, $membership]) }}">
                            @csrf @method('put')
                            <input type="hidden" name="role" value="employee"><input type="hidden" name="active" value="1">
                            <button>Schváliť</button>
                        </form>
                        <form method="post" action="{{ route('admin.member', [$company, $membership]) }}">
                            @csrf @method('delete')
                            <button class="secondary">Zamietnuť</button>
                        </form>
                    </div>
                </li>
            @endforeach
        </ul>
    @endif

    <ul class="list card">
        @foreach($members as $membership)
            <li>
                <div>
                    <strong>{{ $membership->user->name }}</strong>
                    <span class="muted">{{ $membership->user->email }}</span>
                </div>
                <span @class(['muted' => ! $membership->isAdmin()])>{{ $membership->active() ? $membership->role->label() : $membership->status->label() }}</span>
                @if($membership->user_id === auth()->id())
                    <span class="muted">Vy</span>
                @else
                    <a class="button secondary" href="{{ route('admin.member', [$company, $membership]) }}" aria-label="Upraviť {{ $membership->user->name }}">Upraviť</a>
                @endif
            </li>
        @endforeach
    </ul>

    @if($invitations->isNotEmpty())
        <h2>Nevybavené pozvánky</h2>
        <ul class="list card">
            @foreach($invitations as $invitation)
                <li>
                    <div><strong>{{ $invitation->email }}</strong><span class="muted">{{ $invitation->role->label() }}, platí do {{ $invitation->expires_at->timezone('Europe/Bratislava')->format('j. n. Y') }}</span></div>
                    <form method="post" action="{{ route('admin.invitations.delete', [$company, $invitation]) }}">
                        @csrf @method('delete')
                        <button class="secondary">Zrušiť</button>
                    </form>
                </li>
            @endforeach
        </ul>
    @endif

    <div class="columns">
        <section class="card">
            <h2>Pozvať zamestnanca</h2>
            <form method="post" action="{{ route('admin.invitations', $company) }}">
                @csrf
                <x-field name="email" type="email" label="E-mail" autocomplete="off"/>
                <x-role/>
                <button>Vytvoriť pozvánku</button>
            </form>
        </section>
        <section class="card">
            <h2>Kľúč firmy</h2>
            <p>Kto ho zadá pri registrácii alebo po prihlásení, požiada o pripojenie. Prístup dostane, až keď ho tu schválite.</p>
            <x-copy :value="$company->key" label="Kľúč firmy"/>
        </section>
    </div>
</x-admin>
