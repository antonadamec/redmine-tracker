{{-- Nesmie siahať na databázu ani prihlásenie, chyba mohla vzniknúť tam. --}}
<!DOCTYPE html>
<html lang="sk">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>{{ $title }} · Redmine Tracker</title>
    <link rel="stylesheet" href="/app.css">
</head>
<body>
<main class="narrow">
    <p class="brand">Redmine Tracker</p>
    <section class="card"><h1>{{ $title }}</h1><p>{{ $text }}</p><p><a href="/">Na úvod</a></p></section>
</main>
</body>
</html>
