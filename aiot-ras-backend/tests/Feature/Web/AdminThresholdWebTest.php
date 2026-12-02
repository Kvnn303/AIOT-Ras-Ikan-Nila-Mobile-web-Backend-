<?php

namespace Tests\Feature\Web;

use App\Models\SensorReading;
use App\Models\Threshold;
use App\Models\User;
use App\Support\SensorParameter;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AdminThresholdWebTest extends TestCase
{
    use RefreshDatabase;

    private User $admin;

    protected function setUp(): void
    {
        parent::setUp();

        $this->admin = User::factory()->admin()->create();
    }

    private function petugas(): User
    {
        return User::factory()->create(['role' => User::ROLE_PETUGAS]);
    }

    /**
     * @return array<string, mixed>
     */
    private function phThreshold(): array
    {
        return [
            'parameter' => SensorParameter::PH,
            'normal_min' => 6.5,
            'normal_max' => 8.5,
            'danger_min' => 6.0,
            'danger_max' => 9.0,
        ];
    }

    // ----------------------------------------------------------------
    // Akses: tamu (guest), petugas, admin
    // ----------------------------------------------------------------

    public function test_guest_is_redirected_to_login_from_threshold_routes(): void
    {
        $this->get('/admin/thresholds')->assertRedirect('/login');
        $this->patch('/admin/thresholds/ph', $this->phThreshold())->assertRedirect('/login');
    }

    public function test_petugas_is_forbidden_from_threshold_routes(): void
    {
        $petugas = $this->petugas();

        $this->actingAs($petugas)->get('/admin/thresholds')->assertStatus(403);
        $this->actingAs($petugas)->patch('/admin/thresholds/ph', $this->phThreshold())->assertStatus(403);
    }

    public function test_admin_can_view_threshold_table(): void
    {
        Threshold::create($this->phThreshold());
        Threshold::create([
            'parameter' => SensorParameter::TEMPERATURE,
            'normal_min' => 25.0,
            'normal_max' => 32.0,
            'danger_min' => 22.0,
            'danger_max' => 35.0,
        ]);

        $response = $this->actingAs($this->admin)->get('/admin/thresholds');

        $response->assertStatus(200);
        $response->assertSee('Ambang Batas Global');
        $response->assertSee('pH');
        $response->assertSee('Suhu');
        $response->assertSee('6.5');
    }

    public function test_threshold_editor_groups_semantic_ranges_and_uses_parameter_precision(): void
    {
        Threshold::create($this->phThreshold());

        $response = $this->actingAs($this->admin)->get('/admin/thresholds');

        $response->assertOk();
        $response->assertSee('threshold-range-legend', false);
        $response->assertSee('Waspada');
        $response->assertSee('Bahaya');
        $response->assertSee('Normal');
        $response->assertSee('step="0.01"', false);
        $response->assertSee('min-h-11', false);
    }

    public function test_parameters_without_a_threshold_row_are_not_added_automatically(): void
    {
        Threshold::create($this->phThreshold());

        $response = $this->actingAs($this->admin)->get('/admin/thresholds');

        $response->assertStatus(200);
        $response->assertSee('Belum dikonfigurasi');
        $response->assertDontSee('Tambah Parameter');
        $this->assertDatabaseCount('thresholds', 1);
    }

    // ----------------------------------------------------------------
    // Ubah ambang batas
    // ----------------------------------------------------------------

    public function test_admin_can_update_an_existing_threshold(): void
    {
        Threshold::create($this->phThreshold());

        $response = $this->actingAs($this->admin)->patch('/admin/thresholds/ph', [
            'parameter' => SensorParameter::PH,
            'normal_min' => 6.6,
            'normal_max' => 8.4,
            'danger_min' => 6.1,
            'danger_max' => 8.9,
        ]);

        $response->assertRedirect('/admin/thresholds');
        $response->assertSessionHas('success');

        $this->assertDatabaseHas('thresholds', [
            'parameter' => SensorParameter::PH,
            'normal_min' => 6.6,
            'normal_max' => 8.4,
            'danger_min' => 6.1,
            'danger_max' => 8.9,
        ]);
    }

    public function test_inconsistent_threshold_is_rejected_and_old_values_are_kept(): void
    {
        Threshold::create($this->phThreshold());

        $response = $this->actingAs($this->admin)->patch('/admin/thresholds/ph', [
            'parameter' => SensorParameter::PH,
            'normal_min' => 6.5,
            'normal_max' => 8.5,
            'danger_min' => 7.0, // danger_min > normal_min: tidak konsisten
            'danger_max' => 9.0,
        ]);

        $response->assertRedirect('/admin/thresholds');
        $response->assertSessionHasErrors('thresholds');

        $this->assertDatabaseHas('thresholds', [
            'parameter' => SensorParameter::PH,
            'normal_min' => 6.5,
            'danger_min' => 6.0,
        ]);
    }

    public function test_threshold_values_must_be_numeric(): void
    {
        Threshold::create($this->phThreshold());

        $response = $this->actingAs($this->admin)->patch('/admin/thresholds/ph', [
            'normal_min' => 'bukan-angka',
        ]);

        $response->assertSessionHasErrors('normal_min');
        $this->assertDatabaseHas('thresholds', [
            'parameter' => SensorParameter::PH,
            'normal_min' => 6.5,
        ]);
    }

    public function test_updating_threshold_does_not_change_old_sensor_readings(): void
    {
        Threshold::create($this->phThreshold());

        $reading = SensorReading::factory()->create([
            'ph' => 7.2,
            'recorded_at' => now()->subDay(),
        ]);

        $this->actingAs($this->admin)->patch('/admin/thresholds/ph', [
            'normal_min' => 6.8,
            'normal_max' => 8.2,
            'danger_min' => 6.2,
            'danger_max' => 8.8,
        ])->assertSessionHas('success');

        $this->assertDatabaseHas('sensor_readings', [
            'id' => $reading->id,
            'ph' => 7.2,
        ]);
    }
}
