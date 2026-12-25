@props(['value' => \App\Enums\Role::Employee])
<div class="field">
    <label for="role">Rola</label>
    <select id="role" name="role">
        @foreach(\App\Enums\Role::cases() as $role)
            <option value="{{ $role->value }}" @selected(old('role', $value->value) === $role->value)>{{ $role->label() }}</option>
        @endforeach
    </select>
    @error('role')<p class="help error">{{ $message }}</p>@enderror
</div>
