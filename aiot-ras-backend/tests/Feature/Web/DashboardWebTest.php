<?php

namespace Tests\Feature\Web;

use App\Models\Pond;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class DashboardWebTest extends TestCase
{
    use RefreshDatabase;

    public function test_petugas_can_access_dashboard(): void
    {
        $user = User::factory()->create(['role' => User::ROLE_PETUGAS]);

        $this->actingAs($user)->get('/dashboard')->assertStatus(200);
    }

    public function test_admin_can_access_dashboard(): void
    {
        $admin = User::factory()->admin()->create();

        $this->actingAs($admin)->get('/dashboard')->assertStatus(200);
    }

    public function test_dashboard_shows_pond_count_summary(): void
    {
        $user = User::factory()->create(['role' => User::ROLE_PETUGAS]);
        Pond::factory()->count(3)->create();

        $response = $this->actingAs($user)->get('/dashboard');

        $response->assertStatus(200);
        $response->assertSee('kolam', false);
    }

    public function test_dashboard_shows_empty_state_when_no_ponds(): void
    {
        $user = User::factory()->create(['role' => User::ROLE_PETUGAS]);

        $response = $this->actingAs($user)->get('/dashboard');

        $response->assertStatus(200);
    }

    public function test_admin_sidebar_shows_admin_links(): void
    {
        $admin = User::factory()->admin()->create();

        $response = $this->actingAs($admin)->get('/dashboard');

        $response->assertStatus(200);
        $response->assertSee('Perangkat', false);
        $response->assertSee('Ambang Batas', false);
        $response->assertSee('Pengguna', false);
    }

    public function test_petugas_sidebar_does_not_show_admin_links(): void
    {
        $user = User::factory()->create(['role' => User::ROLE_PETUGAS]);

        $response = $this->actingAs($user)->get('/dashboard');

        $response->assertStatus(200);
        $response->assertDontSee(route('web.admin.devices'));
        $response->assertDontSee('Ambang Batas', false);
    }

    public function test_petugas_cannot_access_admin_routes(): void
    {
        $user = User::factory()->create(['role' => User::ROLE_PETUGAS]);

        $this->actingAs($user)->get('/admin/devices')->assertStatus(403);
        $this->actingAs($user)->get('/admin/thresholds')->assertStatus(403);
        $this->actingAs($user)->get('/admin/users')->assertStatus(403);
    }

    public function test_admin_can_access_every_admin_page(): void
    {
        $admin = User::factory()->admin()->create();

        $this->actingAs($admin)->get('/admin/devices')->assertStatus(200);
        $this->actingAs($admin)->get('/admin/thresholds')->assertStatus(200);
        $this->actingAs($admin)->get('/admin/users')->assertStatus(200);
    }

    public function test_admin_device_and_user_pages_render_real_management_content(): void
    {
        $admin = User::factory()->admin()->create();

        $this->actingAs($admin)->get('/admin/devices')
            ->assertStatus(200)
            ->assertSee('Manajemen Perangkat')
            ->assertDontSee('Segera hadir', false);

        $this->actingAs($admin)->get('/admin/users')
            ->assertStatus(200)
            ->assertSee('Manajemen Pengguna')
            ->assertDontSee('Segera hadir', false);
    }

    public function test_dashboard_renders_operator_band_health_and_all_status_categories(): void
    {
        $user = User::factory()->create(['role' => User::ROLE_PETUGAS]);

        $response = $this->actingAs($user)->get(route('web.dashboard'));

        $response->assertOk()
            ->assertSee('data-testid="dashboard-hero"', false)
            ->assertSee('data-testid="dashboard-health-card"', false)
            ->assertSee('data-testid="dashboard-summary-normal"', false)
            ->assertSee('data-testid="dashboard-summary-warning"', false)
            ->assertSee('data-testid="dashboard-summary-danger"', false)
            ->assertSee('data-testid="dashboard-summary-offline"', false)
            ->assertSee('data-testid="dashboard-summary-no-data"', false)
            ->assertSee('Diperbarui', false)
            ->assertSee('WIB', false)
            ->assertSee('Belum ada kolam');
    }

    public function test_shell_icon_controls_keep_accessible_names_and_minimum_hit_area(): void
    {
        $admin = User::factory()->admin()->create();

        $response = $this->actingAs($admin)->get(route('web.dashboard'));

        $response->assertOk()
            ->assertSee('aria-label="Buka menu navigasi"', false)
            ->assertSee('aria-label="Peringatan belum dibaca"', false)
            ->assertSee('aria-label="Mode gelap"', false)
            ->assertSee('min-h-11 min-w-11', false);
    }

    public function test_admin_confirmation_dialogs_keep_modal_semantics(): void
    {
        $admin = User::factory()->admin()->create();
        Pond::factory()->create();

        $response = $this->actingAs($admin)->get(route('web.admin.ponds.index'));

        $response->assertOk()
            ->assertSee('role="dialog"', false)
            ->assertSee('aria-modal="true"', false);
    }
}
