<?php

return [
    'driver' => env('SESSION_DRIVER', 'database'),
    'lifetime' => 120,
    'encrypt' => true,
    'cookie' => 'redmine_tracker_session',
    // Cez https len „secure“. Prázdne = rozhodne sa podľa požiadavky.
    'secure' => str_starts_with((string) env('TRACKER_URL'), 'https://') ?: null,
    'http_only' => true,
    'same_site' => 'lax',
    'serialization' => 'json',
];
