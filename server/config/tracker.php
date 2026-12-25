<?php

return [
    // Podpisuje prístup k oznamom o zmenách. Odvodzuje ho docker/entrypoint.sh.
    'live_key' => env('LIVE_KEY') ?: hash('sha256', 'live|'.env('APP_KEY')),

    // Zostavený webový tracker.
    'web' => env('TRACKER_WEB') ?: public_path('tracker'),
];
