@php($user = $membership->user)
@php($reset = $membership->active() && $user->id !== auth()->id() && $user->belongsOnlyTo($company))
<x-admin :title="$user->name" :company="$company">
    <p class="muted">{{ $user->email }}</p>
    <div class="columns">
        <section class="card">
            <h2>Rola a prístup</h2>
            @if($user->id === auth()->id())
                <p>Vlastnú rolu ani prístup si zmeniť nemôžete, urobí to iný správca.</p>
            @else
                <form method="post">
                    @csrf @method('put')
                    <x-role :value="$membership->role"/>
                    <label class="check"><input type="checkbox" name="active" value="1" @checked($membership->status !== \App\Enums\MembershipStatus::Suspended)>
                        <span>Má prístup do firmy<small>Bez prístupu sa údaje zachovajú.</small></span></label>
                    <button>Uložiť</button>
                </form>
            @endif
        </section>
        <section class="card">
            <h2>Pomoc s prihlásením</h2>
            @if($reset)
                <form method="post" action="{{ route('admin.member.password', [$company, $membership]) }}">
                    @csrf
                    <p>Odkaz, cez ktorý si nastaví nové heslo.</p>
                    <button class="secondary">Vytvoriť odkaz na heslo</button>
                </form>
                @if($user->hasTwoFactor())
                    <form method="post" action="{{ route('admin.member.two-factor', [$company, $membership]) }}">
                        @csrf @method('delete')
                        <p>Ak stratil telefón aj záložné kódy.</p>
                        <button class="secondary">Vypnúť dvojfázové overenie</button>
                    </form>
                @endif
            @else
                <p>Prihlásenie obnovíte len aktívnemu kontu, ktoré patrí iba do vašej firmy. Inak pomôže správca servera.</p>
            @endif
        </section>
    </div>
</x-admin>
