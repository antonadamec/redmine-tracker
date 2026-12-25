<?php

return [
    'guards' => [
        'web' => ['driver' => 'session', 'provider' => 'users'],
        // Appky s tokenom, pozri App\Models\Device.
        'device' => ['driver' => 'device'],
    ],
];
