@props(['value', 'label'])
<div class="copy">
    <input value="{{ $value }}" aria-label="{{ $label }}" readonly>
    <button type="button" class="secondary" data-copy>Kopírovať</button>
</div>
