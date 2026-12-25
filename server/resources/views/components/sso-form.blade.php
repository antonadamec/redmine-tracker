@props(['type', 'title', 'company', 'sso'])
{{-- Tri formuláre na jednej stránke, chyby aj doplnené hodnoty patria len jednému. --}}
@php($mine = ($sso['type'] ?? null) === $type)
@php($active = old('type', $sso['type'] ?? null) === $type)
<details class="card" name="sso" @if($active) open @endif>
    <summary>{{ $title }}@if($mine) <span class="muted">zapnuté</span>@endif</summary>
    {{ $slot }}
    <form method="post" action="{{ route('admin.sso', $company) }}">
        @csrf @method('put')
        <input type="hidden" name="type" value="{{ $type }}">
        {{ $fields }}
        <x-field :bag="$type" name="client_id" label="ID aplikácie (client ID)" :value="$mine ? $sso['client_id'] : null" autocomplete="off" spellcheck="false"/>
        <x-field :bag="$type" name="client_secret" type="password" label="Tajný kľúč (client secret)" :required="! $mine" maxlength="1000" autocomplete="off" :hint="$mine ? 'Uložený. Sem napíšte len nový.' : 'Uloží sa zašifrovaný.'"/>
        <label class="check"><input type="checkbox" name="auto" value="1" @checked($active && old('type') ? old('auto') : ($mine && $sso['auto']))>
            <span>Nových ľudí pustiť hneď<small>Inak ich prvé prihlásenie čaká na vaše schválenie.</small></span></label>
        <button>{{ $mine ? 'Uložiť' : 'Overiť a zapnúť' }}</button>
    </form>
</details>
