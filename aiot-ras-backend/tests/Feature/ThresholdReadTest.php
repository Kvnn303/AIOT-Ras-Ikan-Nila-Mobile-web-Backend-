<?php

namespace Tests\Feature;

use App\Models\Threshold;
use App\Models\User;
use App\Support\SensorParameter;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ThresholdReadTest extends TestCase
{
    use RefreshDatabase;

    protected User $admin;

    protected User $petugas;

    protected function setUp(): void
    {
        parent::setUp();

        $this->admin = User::factory()->admin()->create();
        $this->petugas = User::factory()->create([
            'role' => User::ROLE_PETUGAS,
            'is_active' => true,
        ]);

        Threshold::create([
            'parameter' => SensorParameter::PH,
            'normal_min' => 6.5,
            'normal_max' => 8.5,
            'danger_min' => 6.0,
            'danger_max' => 9.0,
        ]);

        Threshold::create([
            'parameter' => SensorParameter::TEMPERATURE,
            'normal_min' => 25.0,
            'normal_max' => 32.0,
            'danger_min' => 20.0,
            'danger_max' => 35.0,
        ]);
    }

    /**
     * Petugas dapat akses GET /api/thresholds -> 200, struktur data benar.
     */
    public function test_petugas_can_access_thresholds_read_endpoint(): void
    {
        $response = $this->actingAs($this->petugas)->getJson('/api/thresholds');

        $response->assertStatus(200)
            ->assertJsonStructure([
                'data' => [
                    '*' => [
                        'id',
                        'parameter',
                        'label',
                        'unit',
                        'decimals',
                        'normal_min',
                        'normal_max',
                        'danger_min',
                        'danger_max',
                    ],
                ],
            ]);

        $this->assertCount(2, $response->json('data'));
    }

    /**
     * Payload threshold membawa jumlah desimal dari SensorParameter (aditif).
     */
    public function test_threshold_payload_includes_decimals_from_backend_rule(): void
    {
        Threshold::create([
            'parameter' => SensorParameter::AMMONIA,
            'normal_min' => null,
            'normal_max' => 0.05,
            'danger_min' => null,
            'danger_max' => 0.20,
        ]);

        $response = $this->actingAs($this->petugas)->getJson('/api/thresholds');
        $response->assertStatus(200);

        $thresholds = collect($response->json('data'))->keyBy('parameter');

        $this->assertSame(2, $thresholds['ph']['decimals']);
        $this->assertSame(3, $thresholds['ammonia']['decimals']);
    }

    /**
     * Admin juga dapat akses GET /api/thresholds.
     */
    public function test_admin_can_access_thresholds_read_endpoint(): void
    {
        $response = $this->actingAs($this->admin)->getJson('/api/thresholds');

        $response->assertStatus(200);
        $this->assertCount(2, $response->json('data'));
    }

    /**
     * Unauthenticated -> 401.
     */
    public function test_unauthenticated_cannot_access_thresholds_endpoint(): void
    {
        $this->getJson('/api/thresholds')->assertStatus(401);
    }

    /**
     * GET /api/admin/thresholds masih 403 untuk petugas (regresi).
     */
    public function test_petugas_cannot_access_admin_thresholds_endpoint(): void
    {
        $this->actingAs($this->petugas)
            ->getJson('/api/admin/thresholds')
            ->assertStatus(403);
    }
}
