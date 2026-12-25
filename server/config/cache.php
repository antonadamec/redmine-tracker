<?php

// Databáza, aby limity pokusov platili spolu pre všetky bežiace kópie servera.
return [
    'default' => env('CACHE_STORE', 'database'),
];
