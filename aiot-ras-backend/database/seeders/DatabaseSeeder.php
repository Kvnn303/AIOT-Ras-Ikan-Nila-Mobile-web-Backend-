<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Console\Seeds\WithoutModelEvents;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    use WithoutModelEvents;

    /**
     * Seed the application's database.
     * Hanya untuk kebutuhan pengujian dan pengembangan lokal (dev).
     * Password bawaan factory: 'password'.
     */
    public function run(): void
    {
        User::firstOrCreate(
            ['email' => 'admin@ras.local'],
            [
                'name' => 'Admin RAS',
                'password' => 'password',
                'role' => User::ROLE_ADMIN,
                'is_active' => true,
            ]
        );

        User::firstOrCreate(
            ['email' => 'petugas@ras.local'],
            [
                'name' => 'Petugas RAS',
                'password' => 'password',
                'role' => User::ROLE_PETUGAS,
                'is_active' => true,
            ]
        );

        if (app()->environment('local')) {
            $this->call(MonitoringSeeder::class);
        }
    }
}
