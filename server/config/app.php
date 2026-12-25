<?php

return [
    'name' => 'Redmine Tracker',
    'env' => env('APP_ENV', 'production'),
    'debug' => (bool) env('APP_DEBUG', false),

    // Verejná adresa. Prázdna = použije sa adresa, na ktorej stránka práve beží.
    'url' => env('TRACKER_URL') ?: 'http://localhost:8080',
    'fixed_url' => (bool) env('TRACKER_URL'),

    'timezone' => 'UTC',
    'locale' => 'sk',
    'fallback_locale' => 'sk',
    'key' => env('APP_KEY'),
    'previous_keys' => array_filter(explode(',', (string) env('APP_PREVIOUS_KEYS', ''))),
];
