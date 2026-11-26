<?php

namespace Tests\Feature;

use App\Models\Alert;
use App\Models\Device;
use App\Models\Pond;
use App\Models\Threshold;
use App\Support\SensorParameter;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Tests\TestCase;

class DeviceReadingTest extends TestCase
{
    use RefreshDatabase;

    protected Pond $pond;

    protected Device $device;

    protected string $plainKey;

    protected function setUp(): void
    {
        parent::setUp();

        $this->pond = Pond::create([
            'name' => 'Kolam Uji A',
            'location' => 'Sektor 1',
            'control_mode' => Pond::MODE_AUTO,
            'is_active' => true,
        ]);

        $this->plainKey = Str::random(64);
        $this->device = Device::create([
            'pond_id' => $this->pond->id,
            'name' => 'Node Sensor 01',
            'api_key_hash' => hash('sha256', $this->plainKey),
            'is_active' => true,
        ]);

        // Buat ambang batas uji pH
        Threshold::create([
            'parameter' => SensorParameter::PH,
            'normal_min' => 6.5,
            'normal_max' => 8.5,
            'danger_min' => 6.0,
            'danger_max' => 9.0,
        ]);
    }

    public function test_missing_device_key_header_returns_401(): void
    {
        $response = $this->postJson('/api/device/readings', [
            'ph' => 7.2,
        ]);

        $response->assertStatus(401)
            ->assertJson([
                'message' => 'Kunci perangkat wajib disertakan.',
            ]);
    }

    public function test_invalid_device_key_returns_401(): void
    {
        $response = $this->withHeader('X-Device-Key', 'invalid-device-key-12345')
            ->postJson('/api/device/readings', [
                'ph' => 7.2,
            ]);

        $response->assertStatus(401)
            ->assertJson([
                'message' => 'Kunci perangkat tidak valid.',
            ]);
    }

    public function test_inactive_device_returns_403(): void
    {
        $this->device->update(['is_active' => false]);

        $response = $this->withHeader('X-Device-Key', $this->plainKey)
            ->postJson('/api/device/readings', [
                'ph' => 7.2,
            ]);

        $response->assertStatus(403)
            ->assertJson([
                'message' => 'Perangkat dinonaktifkan.',
            ]);
    }

    public function test_empty_parameters_payload_returns_422(): void
    {
        $response = $this->withHeader('X-Device-Key', $this->plainKey)
            ->postJson('/api/device/readings', []);

        $response->assertStatus(422)
            ->assertJsonValidationErrors(['parameters']);
    }

    public function test_out_of_range_sensor_values_rejected_with_422(): void
    {
        $response = $this->withHeader('X-Device-Key', $this->plainKey)
            ->postJson('/api/device/readings', [
                'ph' => 15.5, // > 14
                'water_level' => 105.0, // > 100
                'temperature' => -5.0, // < 0
            ]);

        $response->assertStatus(422)
            ->assertJsonValidationErrors(['ph', 'water_level', 'temperature']);
    }

    public function test_valid_reading_stored_and_updates_last_seen_at(): void
    {
        $payload = [
            'ph' => 7.35,
            'temperature' => 28.5,
            'ammonia' => 0.02,
            'turbidity' => 15.0,
            'water_level' => 85.0,
            'dissolved_oxygen' => 6.5,
        ];

        $response = $this->withHeader('X-Device-Key', $this->plainKey)
            ->postJson('/api/device/readings', $payload);

        $response->assertStatus(201)
            ->assertJsonStructure([
                'id',
                'pond_id',
                'device_id',
                'recorded_at',
                'parameters' => [
                    'ph' => ['value', 'status', 'direction', 'message'],
                ],
            ]);

        $this->assertDatabaseHas('sensor_readings', [
            'pond_id' => $this->pond->id,
            'device_id' => $this->device->id,
            'ph' => 7.35,
        ]);

        $this->device->refresh();
        $this->assertNotNull($this->device->last_seen_at);
    }

    public function test_alert_lifecycle_triggers_warning_danger_and_resolves_when_normal(): void
    {
        // 1. Kirim pH warning low (6.3) -> Peringatan warning dibuat
        $this->withHeader('X-Device-Key', $this->plainKey)
            ->postJson('/api/device/readings', ['ph' => 6.3])
            ->assertStatus(201);

        $this->assertDatabaseCount('alerts', 1);
        $alert = Alert::first();
        $this->assertEquals('warning', $alert->level);
        $this->assertEquals('low', $alert->direction);
        $this->assertNull($alert->resolved_at);

        // 2. Kirim pH danger low (5.8) -> Peringatan aktif diperbarui, TIDAK buat duplikat
        $this->withHeader('X-Device-Key', $this->plainKey)
            ->postJson('/api/device/readings', ['ph' => 5.8])
            ->assertStatus(201);

        $this->assertDatabaseCount('alerts', 1);
        $alert->refresh();
        $this->assertEquals('danger', $alert->level);
        $this->assertNull($alert->resolved_at);

        // 3. Kirim pH kembali normal (7.2) -> Peringatan ditandai resolved_at
        $this->withHeader('X-Device-Key', $this->plainKey)
            ->postJson('/api/device/readings', ['ph' => 7.2])
            ->assertStatus(201);

        $this->assertDatabaseCount('alerts', 1);
        $alert->refresh();
        $this->assertNotNull($alert->resolved_at);
    }
}
