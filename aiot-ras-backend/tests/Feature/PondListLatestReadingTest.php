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

/**
 * GET /api/ponds wajib menyertakan latest_reading (DESIGN.md 6.2/6.3)
 * agar Beranda mobile cukup satu permintaan. Kunci lama tidak berubah.
 */
class PondListLatestReadingTest extends TestCase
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

    private function makePondWithReading(array $values, ?string $lastSeenAt = null): Pond
    {
        $pond = Pond::create([
            'name' => 'Kolam Latest Reading',
            'location' => 'Sektor A',
            'control_mode' => Pond::MODE_AUTO,
            'is_active' => true,
        ]);

        Device::create([
            'pond_id' => $pond->id,
            'name' => 'Node A',
            'api_key_hash' => hash('sha256', 'key-latest'),
            'is_active' => true,
            'last_seen_at' => $lastSeenAt ?? now()->subMinute(),
        ]);

        SensorReading::create(array_merge([
            'pond_id' => $pond->id,
            'recorded_at' => now()->subMinute(),
        ], $values));

        return $pond;
    }

    public function test_pond_list_includes_latest_reading_for_six_parameters(): void
    {
        Threshold::create([
            'parameter' => SensorParameter::PH,
            'normal_min' => 6.5,
            'normal_max' => 8.5,
            'danger_min' => 6.0,
            'danger_max' => 9.0,
        ]);

        $readings = [
            'ph' => 7.2,
            'temperature' => 28.0,
            'ammonia' => 0.12,
            'turbidity' => 5.0,
            'water_level' => 80.0,
            'dissolved_oxygen' => 6.5,
        ];
        $this->makePondWithReading($readings);

        $response = $this->actingAs($this->petugas)->getJson('/api/ponds');

        $response->assertStatus(200);
        $data = $response->json('data.0');

        // Kunci lama tetap ada (tidak ada perubahan yang merusak).
        $this->assertArrayHasKey('overall_status', $data);
        $this->assertArrayHasKey('device_offline', $data);
        $this->assertArrayHasKey('last_reading_at', $data);
        $this->assertArrayHasKey('active_alerts_count', $data);

        $latest = $data['latest_reading'];
        $this->assertNotNull($latest);
        $this->assertNotNull($latest['recorded_at']);
        $this->assertSame(
            SensorParameter::all(),
            array_keys($latest['parameters']),
            'latest_reading harus memuat enam parameter dengan urutan tetap'
        );

        foreach ($readings as $parameter => $value) {
            $entry = $latest['parameters'][$parameter];
            $this->assertEqualsWithDelta((float) $value, (float) $entry['value'], 0.0001);
            $this->assertSame(SensorParameter::unit($parameter), $entry['unit']);
            $this->assertSame('normal', $entry['status']);
        }
    }

    public function test_latest_reading_is_null_when_pond_has_no_reading(): void
    {
        Pond::create([
            'name' => 'Kolam Tanpa Bacaan',
            'location' => 'Sektor B',
            'control_mode' => Pond::MODE_AUTO,
            'is_active' => true,
        ]);

        $response = $this->actingAs($this->petugas)->getJson('/api/ponds');

        $response->assertStatus(200);
        $data = $response->json('data.0');

        $this->assertArrayHasKey('latest_reading', $data);
        $this->assertNull($data['latest_reading']);
        $this->assertNull($data['overall_status']);
    }

    public function test_latest_reading_keeps_parameter_statuses_and_offline_data(): void
    {
        Threshold::create([
            'parameter' => SensorParameter::PH,
            'normal_min' => 6.5,
            'normal_max' => 8.5,
            'danger_min' => 6.0,
            'danger_max' => 9.0,
        ]);
        Threshold::create([
            'parameter' => SensorParameter::AMMONIA,
            'normal_min' => null,
            'normal_max' => 0.05,
            'danger_min' => null,
            'danger_max' => 0.20,
        ]);

        // 6.2 = waspada untuk pH, 0.30 = bahaya untuk amonia.
        $this->makePondWithReading([
            'ph' => 6.2,
            'ammonia' => 0.30,
            'temperature' => 28.0,
        ], now()->subMinutes(30));

        $response = $this->actingAs($this->petugas)->getJson('/api/ponds');

        $response->assertStatus(200);
        $data = $response->json('data.0');

        $this->assertTrue($data['device_offline'], 'Perangkat lama harus Offline');
        $this->assertSame('warning', $data['latest_reading']['parameters']['ph']['status']);
        $this->assertSame('danger', $data['latest_reading']['parameters']['ammonia']['status']);
        $this->assertSame('normal', $data['latest_reading']['parameters']['temperature']['status']);
        // Parameter tanpa nilai tetap dikirim dengan value/status null.
        $this->assertNull($data['latest_reading']['parameters']['turbidity']['value']);
        $this->assertNull($data['latest_reading']['parameters']['turbidity']['status']);
        $this->assertNotNull(
            $data['latest_reading']['recorded_at'],
            'Data lama tetap membawa waktu pembacaan (Data terakhir).'
        );
    }

    public function test_pond_detail_response_stays_unchanged_without_latest_reading(): void
    {
        $pond = $this->makePondWithReading(['ph' => 7.1]);

        $response = $this->actingAs($this->petugas)->getJson('/api/ponds/'.$pond->id);

        $response->assertStatus(200);
        $this->assertArrayNotHasKey(
            'latest_reading',
            $response->json('data'),
            'Endpoint detail tidak diubah; mobile memakai /readings/latest yang lebih lengkap.'
        );
    }
}
