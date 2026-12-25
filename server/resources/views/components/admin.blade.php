@props(['title', 'company' => null])
<x-layout :title="$title" wide>
    <div class="admin">
        <nav class="side" aria-label="Administrácia">
            @foreach(auth()->user()->administeredCompanies() as $item)
                @php($open = $company?->is($item))
                <a href="{{ route('admin.members', $item) }}" @class(['company', 'open' => $open])>{{ $item->name }}</a>
                @if($open)
                    <a class="sub" href="{{ route('admin.members', $item) }}" @if(request()->routeIs('admin.member*')) aria-current="page" @endif>Zamestnanci</a>
                    <a class="sub" href="{{ route('admin.settings', $item) }}" @if(request()->routeIs('admin.settings')) aria-current="page" @endif>Nastavenia</a>
                    <a class="sub" href="{{ route('admin.sso', $item) }}" @if(request()->routeIs('admin.sso')) aria-current="page" @endif>Firemné prihlásenie</a>
                @endif
            @endforeach
            @can('server')
                <a class="company" href="{{ route('admin.server') }}" @if(request()->routeIs('admin.server')) aria-current="page" @endif>Celý server</a>
            @endcan
        </nav>
        <div>
            <h1>{{ $title }}</h1>
            {{ $slot }}
        </div>
    </div>
</x-layout>
