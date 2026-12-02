<?php

namespace Tests\Feature\Web;

use App\Models\Alert;
use App\Models\Pond;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AlertsWebTest extends TestCase
{
    use RefreshDatabase;

    private function petugas(): User
    {
        return User::factory()->create(['role' => User::ROLE_PETUGAS]);
    }

    public function test_petugas_can_access_alerts_page(): void
    {
        $this->actingAs($this->petugas())->get('/alerts')->assertStatus(200);
    }

    public function test_admin_can_access_alerts_page(): void
    {
        $admin = User::factory()->admin()->create();
        $this->actingAs($admin)->get('/alerts')->assertStatus(200);
    }

    public function test_alerts_page_shows_alert_messages(): void
    {
        $pond = Pond::factory()->create();
        Alert::factory()->create([
            'pond_id' => $pond->id,
            'parameter' => 'ph',
            'level' => 'warning',
            'message' => 'pH terlalu rendah (5.00)',
        ]);

        $response = $this->actingAs($this->petugas())->get('/alerts');

        $response->assertStatus(200);
        $response->assertSee('pH terlalu rendah', false);
    }

    public function test_alert_filter_wraps_and_has_large_keyboard_accessible_targets(): void
    {
        $response = $this->actingAs($this->petugas())->get('/alerts');

        $response->assertOk();
        $response->assertSee('flex flex-wrap', false);
        $response->assertSee('min-h-11', false);
        $response->assertSee('aria-current="page"', false);
    }

    public function test_alerts_page_filter_active_shows_only_unresolved(): void
    {
        $pond = Pond::factory()->create();
        Alert::factory()->create([
            'pond_id' => $pond->id,
            'parameter' => 'ph',
            'level' => 'warning',
            'message' => 'Aktif',
            'resolved_at' => null,
        ]);
        Alert::factory()->create([
            'pond_id' => $pond->id,
            'parameter' => 'temperature',
            'level' => 'warning',
            'message' => 'Sudah selesai',
            'resolved_at' => now(),
        ]);

        $response = $this->actingAs($this->petugas())->get('/alerts?filter=active');

        $response->assertStatus(200);
        $response->assertSee('Aktif', false);
        $response->assertDontSee('Sudah selesai', false);
    }

    public function test_mark_alert_as_read_redirects_back(): void
    {
        $pond = Pond::factory()->create();
        $alert = Alert::factory()->create([
            'pond_id' => $pond->id,
            'parameter' => 'ph',
            'level' => 'warning',
            'message' => 'Test',
            'read_at' => null,
        ]);

        $response = $this->actingAs($this->petugas())
            ->post("/alerts/{$alert->id}/read");

        $response->assertRedirect();
        $this->assertNotNull($alert->fresh()->read_at);
    }

    public function test_guest_is_redirected_from_alerts(): void
    {
        $this->get('/alerts')->assertRedirect('/login');
    }
}
