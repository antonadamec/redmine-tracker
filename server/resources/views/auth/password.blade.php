<x-layout title="Nové heslo">
    <section class="card">
        @if($link)
            <h1>Nové heslo</h1>
            <p>Pre konto {{ $link->user->email }}.</p>
            <form method="post">
                @csrf
                <x-new-password/>
                <button>Uložiť heslo</button>
            </form>
        @else
            <h1>Odkaz neplatí</h1>
            <p>Už sa použil alebo vypršal. Požiadajte správcu o nový.</p>
        @endif
    </section>
</x-layout>
