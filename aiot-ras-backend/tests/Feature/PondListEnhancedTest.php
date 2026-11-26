<?php

namespace Tests\Feature;

use App\Models\Device;
use App\Models\Pond;
use App\Models\SensorReading;
use App\Models\Threshold;
use App\Models\User;
use App\Support\SensorParameter;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class PondListEnhancedTest extends TestCase
{
    use RefreshDatabase;

    protected User $petugas;

    protected function setUp(): void
    {
        parent::setUp();

        $this->petugas = User::factory()->create([
            'role' => User::ROLE_PETUGAS,
            'is_active' => true,
        ]);
    }

    /**
     * Pond list includes overall_status, device_offline, last_reading_at.
     * Device online, reading pH normal 7.0.
     */
    public function test_pond_list_includes_overall_status_and_device_fields(): void
    {
        $pond = Pond::create([
            'name' => 'Kolam Test Status',
            'location' => 'Sektor A',
            'control_mode' => Pond::MODE_AUTO,
            'is_active' => true,
        ]);

        Threshold::create([
            'parameter' => SensorParameter::PH,
            'normal_min' => 6.5,
            'normal_max' => 8.5,
            'danger_min' => 6.0,
            'danger_max' => 9.0,
        ]);

        Device::create([
            'pond_id' => $pond->id,
            'name' => 'Sensor Online',
            'api_key_hash' => hash('sha256', 'key-online'),
            'is_active' => true,
            'last_seen_at' => now()->subMinutes(1),
        ]);

        SensorReading::create([
            'pond_id' => $pond->id,
            'recorded_at' => now()->subMinutes(1),
            'ph' => 7.0,
        ]);

        $response = $this->actingAs($this->petugas)->getJson('/api/ponds');

        $response->assertStatus(200);
        $data = $response->json('data.0');

        $this->assertArrayHasKey('overall_status', $data);
        $this->assertArrayHasKey('device_offline', $data);
        $this->assertArrayHasKey('last_reading_at', $data);
        $this->assertSame('normal', $data['overall_status']);
        $this->assertFalse($data['device_offline']);
        $this->assertNotNull($data['last_reading_at']);
        $this->assertSame(0, $data['active_alerts_count']);
    }

    /**
     * overall_status = 'danger' ketika reading pH di luar batas danger.
     */
    public function test_pond_list_overall_status_danger_when_reading_out_of_range(): void
    {
        $pond = Pond::create([
            'name' => 'Kolam Danger',
            'location' => 'Sektor B',
            'control_mode' => Pond::MODE_AUTO,
            'is_active' => true,
        ]);

        Threshold::create([
            'parameter' => SensorParameter::PH,
            'normal_min' => 6.5,
            'normal_max' => 8.5,
            'danger_min' => 6.0,
            'danger_max' => 9.0,
        ]);

        SensorReading::create([
            'pond_id' => $pond->id,
            'recorded_at' => now(),
            'ph' => 5.0, // below danger_min 6.0
        ]);

        $response = $this->actingAs($this->petugas)->getJson('/api/ponds');

        $response->assertStatus(200);
        $data = $response->json('data.0');

        $this->assertSame('danger', $data['overall_status']);
    }

    /**
     * device_offline = true ketika tidak ada device aktif.
     */
    public function test_pond_list_device_offline_when_no_device(): void
    {
        Pond::create([
            'name' => 'Kolam Tanpa Device',
            'location' => 'Sektor C',
            'control_mode' => Pond::MODE_AUTO,
            'is_active' => true,
        ]);

        $response = $this->actingAs($this->petugas)->getJson('/api/ponds');

        $response->assertStatus(200);
        $data = $response->json('data.0');

        $this->assertTrue($data['device_offline']);
    }

    /**
     * overall_status = null, last_reading_at = null ketika tidak ada reading.
     */
    public function test_pond_list_null_status_when_no_reading(): void
    {
        Pond::create([
            'name' => 'Kolam Tanpa Reading',
            'location' => 'Sektor D',
            'control_mode' => Pond::MODE_AUTO,
            'is_active' => true,
        ]);

        $response = $this->actingAs($this->petugas)->getJson('/api/ponds');

        $response->assertStatus(200);
        $data = $response->json('data.0');

        $this->assertNull($data['overall_status']);
        $this->assertNull($data['last_reading_at']);
    }

    /**
     * overall_status = 'warning' ketika reading pH di batas warning.
     */
    public function test_pond_list_overall_status_warning_when_reading_in_warning_range(): void
    {
        $pond = Pond::create([
            'name' => 'Kolam Warning',
            'location' => 'Sektor E',
            'control_mode' => Pond::MODE_AUTO,
            'is_active' => true,
        ]);

        Threshold::create([
            'parameter' => SensorParameter::PH,
            'normal_min' => 6.5,
            'normal_max' => 8.5,
            'danger_min' => 6.0,
            'danger_max' => 9.0,
        ]);

        SensorReading::create([
            'pond_id' => $pond->id,
            'recorded_at' => now(),
            'ph' => 6.2, // between danger_min 6.0 and normal_min 6.5 -> warning
        ]);

        $response = $this->actingAs($this->petugas)->getJson('/api/ponds');

        $response->assertStatus(200);
        $data = $response->json('data.0');

        $this->assertSame('warning', $data['overall_status']);
    }

    /**
     * Device offline ketika last_seen_at lebih dari batas offline.
     */
    public function test_pond_list_device_offline_when_last_seen_exceeds_threshold(): void
    {
        $pond = Pond::create([
            'name' => 'Kolam Device Lama',
            'location' => 'Sektor F',
            'control_mode' => Pond::MODE_AUTO,
            'is_active' => true,
        ]);

        Device::create([
            'pond_id' => $pond->id,
            'name' => 'Sensor Lama',
            'api_key_hash' => hash('sha256', 'key-old'),
            'is_active' => true,
            'last_seen_at' => now()->subMinutes(10), // 10 menit, > 5 menit threshold
        ]);

        $response = $this->actingAs($this->petugas)->getJson('/api/ponds');

        $response->assertStatus(200);
        $data = $response->json('data.0');

        $this->assertTrue($data['device_offline']);
    }
}
