<?php

return [
    /*
    |--------------------------------------------------------------------------
    | Batas Waktu Status Offline Perangkat IoT (Menit)
    |--------------------------------------------------------------------------
    | Jika last_seen_at perangkat lebih lama dari nilai ini (atau null),
    | perangkat dianggap offline.
    */
    'device_offline_minutes' => env('AIOT_DEVICE_OFFLINE_MINUTES', 5),

    'rate_limits' => [
        'login_per_minute' => env('AIOT_LOGIN_RATE_LIMIT', 5),
        'api_per_minute' => env('AIOT_API_RATE_LIMIT', 60),
        'device_per_minute' => env('AIOT_DEVICE_RATE_LIMIT', 120),
    ],

    /*
    |--------------------------------------------------------------------------
    | Warna Bilah Peramban (theme-color)
    |--------------------------------------------------------------------------
    | Token `primary` terang dari DESIGN.md bagian 2.1. Disimpan di konfigurasi
    | agar tidak ada hex yang ditulis langsung di berkas tampilan.
    */
    'theme_color' => '#0B6E78',
];
