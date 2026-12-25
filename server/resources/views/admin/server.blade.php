<x-admin title="Celý server">
    <section class="card">
        <h2>Registrácia</h2>
        <form method="post" action="{{ route('admin.server') }}">
            @csrf @method('put')
            <label class="check"><input type="checkbox" name="registration" value="1" @checked($registration)>
                <span>Ktokoľvek si tu môže zaregistrovať vlastnú firmu<small>Pripojiť sa kľúčom alebo pozvánkou ide aj bez toho.</small></span></label>
            <button>Uložiť</button>
        </form>
    </section>
    <section class="card">
        <h2>Redmine vo vnútornej sieti</h2>
        <p>Firma si nastaví ľubovoľnú verejnú adresu. Adresy, ktoré vedú do vnútornej siete tohto servera, musíte povoliť vy.</p>
        <form method="post" action="{{ route('admin.server.redmine') }}">
            @csrf @method('put')
            <div class="field">
                <label for="internal">Povolené adresy, každá na svojom riadku</label>
                <textarea id="internal" name="internal" rows="3" maxlength="5000" spellcheck="false" placeholder="http://redmine.firma.local">{{ old('internal', implode("\n", $internal)) }}</textarea>
                @error('internal')<p class="help error">{{ $message }}</p>@enderror
            </div>
            <button>Uložiť adresy</button>
        </form>
    </section>
    <h2>Firmy</h2>
    <p class="muted">Dovnútra firmy vidia len jej správcovia.</p>
    <ul class="list card">
        @foreach($companies as $item)
            <li>
                <div><strong>{{ $item->name }}</strong><span class="muted">{{ $item->active ? 'Aktívne kontá: '.$item->members : 'Pozastavená' }}</span></div>
                <form method="post" action="{{ route('admin.server.company', $item) }}">
                    @csrf @method('put')
                    <input type="hidden" name="active" value="{{ $item->active ? 0 : 1 }}">
                    <button class="secondary">{{ $item->active ? 'Pozastaviť' : 'Obnoviť' }}</button>
                </form>
            </li>
        @endforeach
    </ul>
</x-admin>
