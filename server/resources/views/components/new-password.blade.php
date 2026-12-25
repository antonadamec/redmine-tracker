@props(['bag' => 'default', 'label' => 'Heslo'])
<x-field name="password" :bag="$bag" type="password" :label="$label" autocomplete="new-password" minlength="10" hint="Aspoň 10 znakov."/>
<x-field name="password_confirmation" :bag="$bag" type="password" :label="$label.' znova'" autocomplete="new-password" minlength="10"/>
