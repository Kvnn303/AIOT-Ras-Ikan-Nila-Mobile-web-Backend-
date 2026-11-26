<?php

namespace Tests\Feature;

use App\Models\Alert;
use App\Models\Device;
use App\Models\Pond;
use App\Models\SensorReading;
use App\Models\Threshold;
use App\Models\User;
use App\Support\SensorParameter;
use Carbon\Carbon;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class PondMonitoringTest extends TestCase
{
    use RefreshDatabase;

    protected User $petugas;

    protected Pond $pond;

    protected function setUp(): void
    {
        parent::setUp();

        $this->petugas = User::factory()->create([
            'role' => User::ROLE_PETUGAS,
            'is_active' => true,
        ]);

        $this->pond = Pond::create([
            'name' => 'Kolam Monitoring 1',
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
    }

    public function test_unauthenticated_cannot_access_monitoring_endpoints(): void
    {
        $this->getJson('/api/ponds')->assertStatus(401);
        $this->getJson("/api/ponds/{$this->pond->id}")->assertStatus(401);
        $this->getJson("/api/ponds/{$this->pond->id}/readings/latest")->assertStatus(401);
        $this->getJson('/api/alerts')->assertStatus(401);
    }

    public function test_petugas_can_list_and_view_pond(): void
    {
        $response = $this->actingAs($this->petugas)->getJson('/api/ponds');

        $response->assertStatus(200)
            ->assertJsonStructure([
                'data' => [
                    '*' => ['id', 'name', 'location', 'is_active', 'overall_status', 'active_alerts_count', 'device_offline', 'last_reading_at'],
                ],
            ]);

        $showResponse = $this->actingAs($this->petugas)->getJson("/api/ponds/{$this->pond->id}");
        $showResponse->assertStatus(200)
            ->assertJsonPath('data.name', 'Kolam Monitoring 1');
    }

    public function test_latest_reading_returns_evaluated_parameters_and_offline_status(): void
    {
        // 1. Buat perangkat dengan last_seen_at 10 menit lalu (offline)
        Device::create([
            'pond_id' => $this->pond->id,
            'name' => 'Sensor Offline',
            'api_key_hash' => hash('sha256', 'dummy-key'),
            'is_active' => true,
            'last_seen_at' => now()->subMinutes(10),
        ]);

        SensorReading::create([
            'pond_id' => $this->pond->id,
            'recorded_at' => now()->subMinutes(10),
            'ph' => 7.20,
            'temperature' => 28.0,
        ]);

        $response = $this->actingAs($this->petugas)->getJson("/api/ponds/{$this->pond->id}/readings/latest");

        $response->assertStatus(200)
            ->assertJsonPath('device_offline', true)
            ->assertJsonPath('parameters.ph.value', 7.2)
            ->assertJsonPath('parameters.ph.status', 'normal');
    }

    public function test_readings_history_pagination_and_date_filtering(): void
    {
        SensorReading::create([
            'pond_id' => $this->pond->id,
            'recorded_at' => now()->subDays(2),
            'ph' => 7.1,
        ]);

        SensorReading::create([
            'pond_id' => $this->pond->id,
            'recorded_at' => now()->subHours(5),
            'ph' => 7.4,
        ]);

        $from = urlencode(now()->subDay()->toIso8601String());
        $response = $this->actingAs($this->petugas)->getJson("/api/ponds/{$this->pond->id}/readings?from={$from}");

        $response->assertStatus(200);
        $this->assertCount(1, $response->json('data'));
    }

    public function test_series_aggregation_calculates_averages_per_bucket(): void
    {
        SensorReading::create([
            'pond_id' => $this->pond->id,
            'recorded_at' => now()->subHours(2),
            'ph' => 7.0,
        ]);

        SensorReading::create([
            'pond_id' => $this->pond->id,
            'recorded_at' => now()->subHours(2)->addMinutes(10),
            'ph' => 8.0,
        ]);

        $response = $this->actingAs($this->petugas)
            ->getJson("/api/ponds/{$this->pond->id}/readings/series?parameter=ph&bucket=hour");

        $response->assertStatus(200)
            ->assertJsonStructure([
                'pond_id',
                'parameter',
                'bucket',
                'data' => [
                    '*' => ['bucket_start', 'avg', 'min', 'max', 'count'],
                ],
            ]);

        $this->assertGreaterThan(0, count($response->json('data')));
    }

    public function test_series_response_uses_new_field_names(): void
    {
        SensorReading::create([
            'pond_id' => $this->pond->id,
            'recorded_at' => now()->subHours(2),
            'ph' => 7.0,
        ]);

        SensorReading::create([
            'pond_id' => $this->pond->id,
            'recorded_at' => now()->subHours(2)->addMinutes(10),
            'ph' => 8.0,
        ]);

        $response = $this->actingAs($this->petugas)
            ->getJson("/api/ponds/{$this->pond->id}/readings/series?parameter=ph&bucket=hour");

        $response->assertStatus(200);

        $data = $response->json('data');
        $this->assertGreaterThan(0, count($data));

        $firstPoint = $data[0];
        // Field baru harus ada
        $this->assertArrayHasKey('bucket_start', $firstPoint);
        $this->assertArrayHasKey('avg', $firstPoint);
        $this->assertArrayHasKey('min', $firstPoint);
        $this->assertArrayHasKey('max', $firstPoint);
        $this->assertArrayHasKey('count', $firstPoint);

        // Field lama tidak boleh ada
        $this->assertArrayNotHasKey('bucket', $firstPoint);
        $this->assertArrayNotHasKey('average', $firstPoint);
        $this->assertArrayNotHasKey('parameter', $firstPoint);

        // bucket_start harus bisa di-parse sebagai ISO 8601
        $parsed = Carbon::parse($firstPoint['bucket_start']);
        $this->assertInstanceOf(Carbon::class, $parsed);
    }

    public function test_series_includes_status_per_point_from_threshold_evaluator(): void
    {
        SensorReading::create([
            'pond_id' => $this->pond->id,
            'recorded_at' => now()->subHours(3),
            'ph' => 6.2,
        ]);

        SensorReading::create([
            'pond_id' => $this->pond->id,
            'recorded_at' => now()->subHours(2),
            'ph' => 9.4,
        ]);

        SensorReading::create([
            'pond_id' => $this->pond->id,
            'recorded_at' => now()->subHours(1),
            'ph' => 7.2,
        ]);

        $response = $this->actingAs($this->petugas)
            ->getJson("/api/ponds/{$this->pond->id}/readings/series?parameter=ph&bucket=hour");

        $response->assertStatus(200);

        // Ambang dari tabel thresholds: 6,5-8,5 normal, 6,0-9,0 bahaya.
        $this->assertSame(
            ['warning', 'danger', 'normal'],
            array_column($response->json('data'), 'status')
        );
    }

    public function test_series_filter_from_to(): void
    {
        $day1 = now()->subDays(2)->startOfDay();
        $day2 = now()->subDays(1)->startOfDay();

        SensorReading::create([
            'pond_id' => $this->pond->id,
            'recorded_at' => $day1->copy()->addHours(10),
            'ph' => 7.0,
        ]);

        SensorReading::create([
            'pond_id' => $this->pond->id,
            'recorded_at' => $day2->copy()->addHours(10),
            'ph' => 7.5,
        ]);

        // Filter from=day2 -> hanya 1 data poin (hari 2)
        $fromDate = $day2->toDateString();
        $response = $this->actingAs($this->petugas)
            ->getJson("/api/ponds/{$this->pond->id}/readings/series?parameter=ph&bucket=day&from={$fromDate}");
        $response->assertStatus(200);
        $this->assertCount(1, $response->json('data'));

        // Filter to=day1 akhir hari -> hanya 1 data poin (hari 1)
        $toDate = $day1->copy()->endOfDay()->toDateTimeString();
        $response2 = $this->actingAs($this->petugas)
            ->getJson("/api/ponds/{$this->pond->id}/readings/series?parameter=ph&bucket=day&to=".urlencode($toDate));
        $response2->assertStatus(200);
        $this->assertCount(1, $response2->json('data'));
    }

    public function test_alerts_listing_and_mark_as_read(): void
    {
        $alert = Alert::create([
            'pond_id' => $this->pond->id,
            'parameter' => SensorParameter::PH,
            'level' => 'warning',
            'direction' => 'low',
            'value' => 6.2,
            'message' => 'pH terlalu rendah (6.20)',
            'triggered_at' => now(),
        ]);

        // List active alerts
        $response = $this->actingAs($this->petugas)->getJson('/api/alerts?active=1');
        $response->assertStatus(200);
        $this->assertCount(1, $response->json('data'));

        // Mark as read
        $patchResponse = $this->actingAs($this->petugas)->patchJson("/api/alerts/{$alert->id}/read");
        $patchResponse->assertStatus(200)
            ->assertJsonPath('data.is_active', true);

        $alert->refresh();
        $this->assertNotNull($alert->read_at);
    }

    public function test_pond_summary_endpoint(): void
    {
        $response = $this->actingAs($this->petugas)->getJson("/api/ponds/{$this->pond->id}/summary");

        $response->assertStatus(200)
            ->assertJsonStructure([
                'pond_id',
                'pond_name',
                'control_mode',
                'is_active',
                'active_alerts_count',
                'device_offline',
                'latest_reading',
            ]);
    }
}
