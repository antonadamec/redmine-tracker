@props(['title', 'wide' => false])
<!DOCTYPE html>
<html lang="sk">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="color-scheme" content="light dark">
    <title>{{ $title }} · Redmine Tracker</title>
    <link rel="stylesheet" href="/app.css">
    <script src="/app.js" defer></script>
</head>
<body>
@auth
    <header class="band">
        <a class="brand" href="{{ route('home') }}">Redmine Tracker</a>
        <nav>
            <a href="{{ route('home') }}">Tracker</a>
            <a href="{{ route('companies') }}" @if(request()->routeIs('companies')) aria-current="page" @endif>Moje firmy</a>
            @if(auth()->user()->administersServer() || auth()->user()->administeredCompanies()->isNotEmpty())
                <a href="{{ route('admin.home') }}" @if(request()->routeIs('admin.*')) aria-current="page" @endif>Administrácia</a>
            @endif
            <a href="{{ route('account') }}" @if(request()->routeIs('account*')) aria-current="page" @endif>Moje konto</a>
        </nav>
        <form method="post" action="{{ route('logout') }}">@csrf<button class="quiet">Odhlásiť</button></form>
    </header>
@endauth
<main @class(['wide' => $wide, 'narrow' => ! $wide])>
    @guest<p class="brand">Redmine Tracker</p>@endguest
    @if(session('status'))<p class="notice" role="status">{{ session('status') }}</p>@endif
    @error('limit')<p class="notice error" role="alert">{{ $message }}</p>@enderror
    {{ $slot }}
</main>
</body>
</html>
