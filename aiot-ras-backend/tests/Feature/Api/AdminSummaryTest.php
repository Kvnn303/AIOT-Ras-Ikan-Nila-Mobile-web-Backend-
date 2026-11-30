<?php

namespace Tests\Feature\Api;

use App\Models\Alert;
use App\Models\Device;
use App\Models\Pond;
use App\Models\SensorReading;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AdminSummaryTest extends TestCase
{
    use RefreshDatabase;

    public function test_summary_requires_authentication_and_admin_role(): void
    {
        $this->getJson('/api/v1/admin/summary')
            ->assertUnauthorized()
            ->assertJsonStructure(['message', 'code'])
            ->assertJsonPath('code', 'unauthenticated');

        $petugas = User::factory()->create(['role' => User::ROLE_PETUGAS]);

        $this->actingAs($petugas)->getJson('/api/v1/admin/summary')
            ->assertForbidden()
            ->assertJsonStructure(['message', 'code'])
            ->assertJsonPath('code', 'forbidden');
    }

    public function test_admin_summary_aggregates_status_connectivity_alerts_and_users(): void
    {
        Carbon::setTestNow(Carbon::parse('2026-11-18 02:00:00 UTC'));
        config(['aiot.device_offline_minutes' => 5]);

        $admin = User::factory()->admin()->create(['is_active' => true]);
        User::factory()->create([
            'role' => User::ROLE_PETUGAS,
            'is_active' => true,
            'google_id' => 'google-subject-fixture',
        ]);
        User::factory()->create([
            'role' => User::ROLE_PETUGAS,
            'is_active' => false,
        ]);

        $noDataPond = Pond::factory()->create(['is_active' => true]);
        Device::create([
            'pond_id' => $noDataPond->id,
            'name' => 'Perangkat tanpa data',
            'api_key_hash' => hash('sha256', 'summary-device-key-1'),
            'is_active' => true,
            'last_seen_at' => now()->subMinutes(20),
        ]);

        $normalPond = Pond::factory()->create(['is_active' => true]);
        Device::create([
            'pond_id' => $normalPond->id,
            'name' => 'Perangkat aktif',
            'api_key_hash' => hash('sha256', 'summary-device-key-2'),
            'is_active' => true,
            'last_seen_at' => now()->subMinute(),
        ]);
        SensorReading::create([
            'pond_id' => $normalPond->id,
            'recorded_at' => now()->subMinute(),
            'ph' => 7.2,
        ]);

        $offlinePond = Pond::factory()->create(['is_active' => false]);
        Device::create([
            'pond_id' => $offlinePond->id,
            'name' => 'Perangkat offline',
            'api_key_hash' => hash('sha256', 'summary-device-key-3'),
            'is_active' => true,
            'last_seen_at' => now()->subMinutes(10),
        ]);
        SensorReading::create([
            'pond_id' => $offlinePond->id,
            'recorded_at' => now()->subMinutes(10),
            'ph' => 7.2,
        ]);

        Alert::factory()->create(['pond_id' => $normalPond->id, 'read_at' => null]);
        Alert::factory()->create(['pond_id' => $normalPond->id, 'read_at' => now()]);
        Alert::factory()->create([
            'pond_id' => $offlinePond->id,
            'resolved_at' => now(),
            'read_at' => null,
        ]);

        $response = $this->actingAs($admin)->getJson('/api/v1/admin/summary');

        $response->assertOk()->assertJsonStructure([
            'data' => [
                'ponds' => ['total', 'active', 'by_status' => [
                    'normal', 'warning', 'danger', 'offline', 'no_data',
                ]],
                'devices' => ['total', 'active', 'offline'],
                'alerts' => ['active', 'unread'],
                'users' => ['total', 'active', 'admin', 'petugas', 'google_linked'],
                'generated_at',
            ],
        ]);

        $data = $response->json('data');
        $this->assertSame(3, $data['ponds']['total']);
        $this->assertSame(2, $data['ponds']['active']);
        $this->assertSame(1, $data['ponds']['by_status']['normal']);
        $this->assertSame(1, $data['ponds']['by_status']['offline']);
        $this->assertSame(1, $data['ponds']['by_status']['no_data']);
        $this->assertSame(3, array_sum($data['ponds']['by_status']));
        $this->assertSame(3, $data['devices']['total']);
        $this->assertSame(3, $data['devices']['active']);
        $this->assertSame(2, $data['devices']['offline']);
        $this->assertSame(2, $data['alerts']['active']);
        $this->assertSame(2, $data['alerts']['unread']);
        $this->assertSame(3, $data['users']['total']);
        $this->assertSame(2, $data['users']['active']);
        $this->assertSame(1, $data['users']['admin']);
        $this->assertSame(2, $data['users']['petugas']);
        $this->assertSame(1, $data['users']['google_linked']);
        $this->assertMatchesRegularExpression('/Z$/', $data['generated_at']);
        $this->assertStringNotContainsString('google_id', $response->getContent());
        $this->assertStringNotContainsString('google-subject-fixture', $response->getContent());
        $this->assertStringNotContainsString('email', $response->getContent());
    }
}
