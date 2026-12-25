<x-layout title="Prihlásenie appky">
    <section class="card">
        <h1>Prihlásenie appky</h1>
        @if($connect)
            <p>Appka na zariadení <strong>{{ $connect->name }}</strong> sa chce prihlásiť ako {{ auth()->user()->email }}.</p>
            <p>Pokračujte len vtedy, ak ste prihlásenie práve spustili vy a appka ukazuje tento kód:</p>
            <p class="big-code">{{ $connect->code }}</p>
            <div class="actions">
                <form method="post">@csrf<button>Prihlásiť appku</button></form>
                <form method="post">@csrf @method('delete')<button class="secondary">Odmietnuť</button></form>
            </div>
        @else
            <p>Odkaz už neplatí. Spustite prihlásenie v appke znova.</p>
        @endif
    </section>
</x-layout>
