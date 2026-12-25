<?php

use Pdo\Mysql;

return [
    'default' => env('DB_CONNECTION', 'mysql'),

    // Zvyšok nastavení dopĺňa Laravel.
    'connections' => [
        'mysql' => [
            'driver' => 'mysql',
            'host' => env('DB_HOST', '127.0.0.1'),
            'port' => env('DB_PORT', '3306'),
            'database' => env('DB_DATABASE', 'tracker'),
            'username' => env('DB_USERNAME', 'tracker'),
            'password' => env('DB_PASSWORD', ''),
            'charset' => 'utf8mb4',
            'collation' => 'utf8mb4_unicode_ci',
            'prefix' => '',
            'prefix_indexes' => true,
            'strict' => true,
            'engine' => 'InnoDB',
            // V spravovanej databáze mimo clustra možno treba overené TLS.
            'options' => array_filter([
                Mysql::ATTR_SSL_CA => env('DB_SSL_CA'),
            ]),
        ],
    ],
];
