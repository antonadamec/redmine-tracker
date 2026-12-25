<?php

// Server sám https nerobí. Ak je verejná adresa https, stojí pred ním proxy,
// a tá je na súkromnej adrese, pokiaľ sa nepovie inak.
return [
    'proxies' => env('TRUSTED_PROXIES')
        ?: (str_starts_with((string) env('TRACKER_URL'), 'https://') ? 'PRIVATE_SUBNETS' : null),
];
