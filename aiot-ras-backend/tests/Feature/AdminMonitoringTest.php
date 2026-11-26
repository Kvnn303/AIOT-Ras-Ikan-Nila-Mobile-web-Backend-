<?php

namespace Tests\Feature;

use App\Models\Device;
use App\Models\Pond;
use App\Models\Threshold;
use App\Models\User;
use App\Support\SensorParameter;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AdminMonitoringTest extends TestCase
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
        ]);
    }

    public function test_petugas_forbidden_from_admin_monitoring_endpoints(): void
    {
        $this->actingAs($this->petugas)->getJson('/api/admin/ponds')->assertStatus(403);
        $this->actingAs($this->petugas)->getJson('/api/admin/devices')->assertStatus(403);
        $this->actingAs($this->petugas)->getJson('/api/admin/thresholds')->assertStatus(403);
    }

    public function test_admin_can_crud_ponds(): void
    {
        // 1. Create Pond
        $storeResponse = $this->actingAs($this->admin)->postJson('/api/admin/ponds', [
            'name' => 'Kolam Terpal 01',
            'location' => 'Blok B1',
            'control_mode' => 'auto',
            'is_active' => true,
        ]);
        $storeResponse->assertStatus(201);
        $pondId = $storeResponse->json('data.id');

        // 2. Show Pond
        $this->actingAs($this->admin)->getJson("/api/admin/ponds/{$pondId}")
            ->assertStatus(200)
            ->assertJsonPath('data.name', 'Kolam Terpal 01');

        // 3. Update Pond
        $this->actingAs($this->admin)->putJson("/api/admin/ponds/{$pondId}", [
            'name' => 'Kolam Terpal 01 Diperbarui',
        ])->assertStatus(200)
            ->assertJsonPath('data.name', 'Kolam Terpal 01 Diperbarui');

        // 4. Delete Pond
        $this->actingAs($this->admin)->deleteJson("/api/admin/ponds/{$pondId}")
            ->assertStatus(200);
        $this->assertDatabaseMissing('ponds', ['id' => $pondId]);
    }

    public function test_admin_can_create_device_and_rotate_key(): void
    {
        $pond = Pond::create([
            'name' => 'Kolam Device Test',
            'location' => 'Blok C',
        ]);

        // 1. Create Device (menampilkan plain_api_key sekali saja)
        $storeResponse = $this->actingAs($this->admin)->postJson('/api/admin/devices', [
            'pond_id' => $pond->id,
            'name' => 'ESP32 Gateway Utama',
        ]);

        $storeResponse->assertStatus(201)
            ->assertJsonStructure([
                'data' => ['id', 'name', 'plain_api_key', 'is_active', 'is_online'],
            ]);

        $plainKey = $storeResponse->json('data.plain_api_key');
        $this->assertNotEmpty($plainKey);
        $deviceId = $storeResponse->json('data.id');

        // 2. Rotate Key
        $rotateResponse = $this->actingAs($this->admin)->postJson("/api/admin/devices/{$deviceId}/rotate-key");
        $rotateResponse->assertStatus(200)
            ->assertJsonStructure(['message', 'device_id', 'plain_api_key']);

        $newKey = $rotateResponse->json('plain_api_key');
        $this->assertNotEquals($plainKey, $newKey);
    }

    public function test_admin_can_manage_thresholds_with_consistency_validation(): void
    {
        // 1. Simpan ambang batas konsisten
        $payload = [
            'parameter' => SensorParameter::PH,
            'normal_min' => 6.5,
            'normal_max' => 8.5,
            'danger_min' => 6.0,
            'danger_max' => 9.0,
        ];

        $response = $this->actingAs($this->admin)->postJson('/api/admin/thresholds', $payload);
        $response->assertStatus(200)
            ->assertJsonPath('data.normal_min', 6.5);

        // 2. Tolak ambang batas inkonsisten (danger_min > normal_min) dengan 422
        $inconsistentPayload = [
            'parameter' => SensorParameter::PH,
            'normal_min' => 6.0,
            'normal_max' => 8.5,
            'danger_min' => 7.0, // Salah: danger_min lebih besar dari normal_min
            'danger_max' => 9.0,
        ];

        $failResponse = $this->actingAs($this->admin)->postJson('/api/admin/thresholds', $inconsistentPayload);
        $failResponse->assertStatus(422)
            ->assertJsonValidationErrors(['thresholds']);

        // 3. Show & Delete Threshold
        $this->actingAs($this->admin)->getJson('/api/admin/thresholds/'.SensorParameter::PH)
            ->assertStatus(200);

        $this->actingAs($this->admin)->deleteJson('/api/admin/thresholds/'.SensorParameter::PH)
            ->assertStatus(200);

        $this->assertDatabaseMissing('thresholds', ['parameter' => SensorParameter::PH]);
    }
}
