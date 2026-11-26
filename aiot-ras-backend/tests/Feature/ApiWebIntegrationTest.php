<?php

namespace Tests\Feature;

use App\Models\Alert;
use App\Models\Pond;
use App\Models\SensorReading;
use App\Models\Threshold;
use App\Models\User;
use App\Services\AlertService;
use App\Services\PondMonitoringService;
use App\Support\SensorParameter;
use Carbon\Carbon;
use Illuminate\Foundation\Http\Middleware\ValidateCsrfToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;
use Tests\TestCase;

class ApiWebIntegrationTest extends TestCase
{
    use RefreshDatabase;

    public function test_chart_ajax_data_matches_the_v1_series_endpoint(): void
    {
        Carbon::setTestNow(Carbon::parse('2026-11-26T08:00:00Z'));

        try {
            $user = User::factory()->create(['role' => User::ROLE_PETUGAS]);
            $pond = Pond::factory()->create();
            Threshold::create([
                'parameter' => SensorParameter::PH,
                'normal_min' => 6.5,
                'normal_max' => 8.5,
                'danger_min' => 6.0,
                'danger_max' => 9.0,
            ]);
            SensorReading::factory()->create([
                'pond_id' => $pond->id,
                'ph' => 7.2,
                'recorded_at' => now()->subHour(),
            ]);

            $this->actingAs($user);
            $from = urlencode(now()->subHours(24)->toIso8601String());
            $versioned = $this->getJson("/api/v1/ponds/{$pond->id}/readings/series?parameter=ph&from={$from}&bucket=hour");

            $versioned->assertOk();
            $expected = app(PondMonitoringService::class)->getSeries($pond, 'ph', now()->subHours(24)->toIso8601String(), bucket: 'hour');
            $this->assertSame($expected, $versioned->json('data'));
            $this->getJson("/ponds/{$pond->id}/chart-data?parameter=ph&range=24h")->assertNotFound();
        } finally {
            Carbon::setTestNow();
        }
    }

    public function test_alert_polling_ajax_matches_the_v1_recent_alert_endpoint(): void
    {
        $user = User::factory()->create(['role' => User::ROLE_PETUGAS]);
        $pond = Pond::factory()->create(['name' => 'Kolam Notifikasi']);
        Alert::factory()->create([
            'pond_id' => $pond->id,
            'parameter' => SensorParameter::PH,
            'level' => Alert::LEVEL_DANGER,
            'message' => 'Peringatan ilustrasi',
            'read_at' => null,
            'resolved_at' => null,
        ]);

        $this->actingAs($user);
        $versioned = $this->getJson('/api/v1/alerts/recent');

        $versioned->assertOk();
        $this->assertSame(app(AlertService::class)->recentSummary(), $versioned->json());
        $this->getJson('/alerts/recent')->assertNotFound();
    }

    public function test_web_session_authenticates_against_v1_api(): void
    {
        $user = User::factory()->create(['role' => User::ROLE_PETUGAS]);

        $this->actingAs($user, 'web')
            ->withHeader('Origin', 'http://127.0.0.1:8000')
            ->getJson('/api/v1/ponds')
            ->assertOk();
    }

    public function test_petugas_session_cannot_access_admin_api_routes(): void
    {
        $user = User::factory()->create(['role' => User::ROLE_PETUGAS]);

        $this->actingAs($user, 'web')
            ->getJson('/api/v1/admin/ponds')
            ->assertForbidden();
    }

    public function test_stateful_mutating_api_request_without_csrf_is_rejected(): void
    {
        config(['app.env' => 'local']);
        $csrfMiddleware = config('sanctum.middleware.validate_csrf_token');
        app()->instance($csrfMiddleware, new class(app(), app('encrypter')) extends ValidateCsrfToken
        {
            protected function runningUnitTests(): bool
            {
                return false;
            }
        });

        $this->withHeader('Origin', 'http://127.0.0.1:8000')
            ->postJson('/api/v1/logout')
            ->assertStatus(419);
    }

    public function test_bearer_login_from_localhost_web_origin_does_not_require_csrf(): void
    {
        $password = Str::random(48);
        $user = User::factory()->create(['password' => Hash::make($password)]);
        $csrfMiddleware = config('sanctum.middleware.validate_csrf_token');
        app()->instance($csrfMiddleware, new class(app(), app('encrypter')) extends ValidateCsrfToken
        {
            protected function runningUnitTests(): bool
            {
                return false;
            }
        });

        $this->withHeader('Origin', 'http://localhost:5173')
            ->postJson('/api/v1/login', ['email' => $user->email, 'password' => $password])
            ->assertOk()
            ->assertJsonStructure(['token', 'user']);
    }
}
