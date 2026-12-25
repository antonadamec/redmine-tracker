@props(['name', 'label', 'type' => 'text', 'value' => null, 'hint' => null, 'bag' => 'default', 'id' => null])
@php($id ??= $bag.'-'.$name)
@php($error = $errors->getBag($bag)->first($name))
<div class="field">
    <label for="{{ $id }}">{{ $label }}</label>
    <input id="{{ $id }}" name="{{ $name }}" type="{{ $type }}"
        @if(! in_array($type, ['password', 'file'], true)) value="{{ old($name, $value) }}" @endif
        @if($error || $hint) aria-describedby="{{ $id }}-help" @endif
        @if($error) aria-invalid="true" @endif
        {{ $attributes->merge(['required' => true, 'maxlength' => $type === 'password' ? 200 : 255]) }}>
    @if($error)
        <p class="help error" id="{{ $id }}-help">{{ $error }}</p>
    @elseif($hint)
        <p class="help" id="{{ $id }}-help">{{ $hint }}</p>
    @endif
</div>
