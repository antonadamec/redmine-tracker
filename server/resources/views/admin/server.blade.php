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
