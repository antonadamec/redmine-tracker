<x-layout title="Prepojiť firemné konto">
    <section class="card">
        <h1>Prepojiť firemné konto?</h1>
        <p>Firemné konto <strong>{{ $email }}</strong> sa prepojí s vaším kontom {{ auth()->user()->email }}. Do firmy <strong>{{ $company->name }}</strong> sa potom prihlásite aj ním.</p>
        <p class="muted">Pokračujte, len ak ste to práve spustili vy a firmu poznáte. K iným firmám ani k heslu sa firemným kontom nikto nedostane.</p>
        <div class="actions">
            <form method="post" action="{{ route('sso.link') }}">@csrf<button>Prepojiť</button></form>
            <a class="button secondary" href="{{ route('home') }}">Neprepájať</a>
        </div>
    </section>
</x-layout>
