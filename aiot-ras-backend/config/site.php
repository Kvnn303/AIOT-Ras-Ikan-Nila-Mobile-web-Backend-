<?php

return [
    /*
    |--------------------------------------------------------------------------
    | Lokasi Publik Kolam
    |--------------------------------------------------------------------------
    | Diisi lewat environment agar halaman welcome dapat menampilkan lokasi
    | tanpa menyentuh basis data. Biarkan kosong bila lokasi tidak dipublikasikan.
    */
    'location' => [
        'name' => env('SITE_LOCATION_NAME'),
        'lat' => env('SITE_LOCATION_LAT'),
        'lon' => env('SITE_LOCATION_LON'),
    ],
];
