<?php

namespace Database\Seeders;

use App\Models\Device;
use App\Models\Pond;
use App\Models\Threshold;
use App\Support\SensorParameter;
use Illuminate\Database\Seeder;
use Illuminate\Support\Str;

class MonitoringSeeder extends Seeder
{
    /**
     * Run the database seeds.
     * PERINGATAN / DISCLAIMER:
     * Nilai ambang batas di bawah ini adalah PLACEHOLDER UNTUK KEBUTUHAN DEMO & PENGEMBANGAN LOKAL SAJA,
     * dan BELUM divalidasi oleh pembudidaya ikan, pakar akuakultur, atau literatur ilmiah.
     * Angka ini BUKAN ACUAN untuk operasi budidaya RAS komersial nyata.
     */
    public function run(): void
    {
        // 1. Buat satu kolam demo
        $pond = Pond::firstOrCreate(
            ['name' => 'Kolam Demo RAS 1'],
            [
                'location' => 'Fasilitas Riset Akuakultur Blok A',
                'control_mode' => Pond::MODE_AUTO,
                'is_active' => true,
            ]
        );

        // 2. Buat satu perangkat demo jika belum ada
        $device = Device::where('pond_id', $pond->id)->first();
        if (! $device) {
            $plainKey = Str::random(64);
            $hash = hash('sha256', $plainKey);

            $device = Device::create([
                'pond_id' => $pond->id,
                'name' => 'Node Sensor Kolam 1',
                'api_key_hash' => $hash,
                'is_active' => true,
                'last_seen_at' => now(),
            ]);

            if ($this->command) {
                $this->command->warn('================================================================');
                $this->command->info("DEMO DEVICE CREATED: {$device->name}");
                $this->command->info("PLAIN X-DEVICE-KEY: {$plainKey}");
                $this->command->warn('Kunci ini hanya ditampilkan sekali saat seeding. Simpan untuk pengujian!');
                $this->command->warn('================================================================');
            }
        }

        // 3. Konfigurasi Ambang Batas Awal (Placeholder Demo)
        $initialThresholds = [
            [
                'parameter' => SensorParameter::PH,
                'normal_min' => 6.5,
                'normal_max' => 8.5,
                'danger_min' => 6.0,
                'danger_max' => 9.0,
            ],
            [
                'parameter' => SensorParameter::TEMPERATURE,
                'normal_min' => 25.0,
                'normal_max' => 32.0,
                'danger_min' => 22.0,
                'danger_max' => 35.0,
            ],
            [
                'parameter' => SensorParameter::AMMONIA,
                'normal_min' => null,
                'normal_max' => 0.05,
                'danger_min' => null,
                'danger_max' => 0.20,
            ],
            [
                'parameter' => SensorParameter::TURBIDITY,
                'normal_min' => null,
                'normal_max' => 50.0,
                'danger_min' => null,
                'danger_max' => 100.0,
            ],
            [
                'parameter' => SensorParameter::WATER_LEVEL,
                'normal_min' => 70.0,
                'normal_max' => null,
                'danger_min' => 50.0,
                'danger_max' => null,
            ],
            [
                'parameter' => SensorParameter::DISSOLVED_OXYGEN,
                'normal_min' => 5.0,
                'normal_max' => null,
                'danger_min' => 3.0,
                'danger_max' => null,
            ],
        ];

        foreach ($initialThresholds as $t) {
            Threshold::updateOrCreate(
                ['parameter' => $t['parameter']],
                $t
            );
        }
    }
}
