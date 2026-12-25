<x-layout title="Moje firmy" wide>
    <h1>Moje firmy</h1>
    @if($memberships->isEmpty())
        <p>Zatiaľ nepatríte do žiadnej firmy.</p>
    @else
        <ul class="list card">
            @foreach($memberships as $membership)
                <li>
                    <div>
                        <strong>{{ $membership->company->name }}</strong>
                        <span class="muted">{{ $membership->active() ? $membership->role->label() : ($membership->company->active ? $membership->status->label() : 'Firma je pozastavená') }}</span>
                    </div>
                    @if($membership->isAdmin())<a class="button secondary" href="{{ route('admin.members', $membership->company) }}">Spravovať</a>@endif
                </li>
            @endforeach
        </ul>
    @endif
    @if($only)
        <p class="muted">Prihlásili ste sa firemným kontom, preto vidíte len túto firmu. Ostatné nájdete po prihlásení e-mailom a heslom.</p>
    @else
    <div class="columns">
        <section class="card">
            <h2>Pripojiť sa k firme</h2>
            <form method="post" action="{{ route('companies.join') }}">
                @csrf
                <x-field name="key" label="Kľúč firmy" class="code" placeholder="XXXX-XXXX-XXXX" autocomplete="off" spellcheck="false" maxlength="50" hint="Pripojenie schváli správca firmy."/>
                <button class="secondary">Pripojiť sa</button>
            </form>
        </section>
        @can('found')
            <section class="card">
                <h2>Založiť novú firmu</h2>
                <form method="post" action="{{ route('companies.store') }}">
                    @csrf
                    <x-field bag="found" name="company" label="Názov firmy" autocomplete="off" hint="Oddelené prostredie, ktoré budete spravovať vy."/>
                    <button class="secondary">Založiť firmu</button>
                </form>
            </section>
        @endcan
    </div>
    @endif
</x-layout>
