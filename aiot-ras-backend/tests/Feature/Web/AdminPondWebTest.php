<?php

namespace Tests\Feature\Web;

use App\Models\Device;
use App\Models\Pond;
use App\Models\SensorReading;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AdminPondWebTest extends TestCase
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

    // ----------------------------------------------------------------
    // Akses: tamu (guest), petugas, admin
    // ----------------------------------------------------------------

    public function test_guest_is_redirected_to_login_from_every_admin_pond_route(): void
    {
        $pond = Pond::factory()->create();

        $this->get('/admin/ponds')->assertRedirect('/login');
        $this->get('/admin/ponds/create')->assertRedirect('/login');
        $this->post('/admin/ponds', ['name' => 'Kolam Uji'])->assertRedirect('/login');
        $this->get("/admin/ponds/{$pond->id}/edit")->assertRedirect('/login');
        $this->put("/admin/ponds/{$pond->id}", ['name' => 'Kolam Uji'])->assertRedirect('/login');
        $this->patch("/admin/ponds/{$pond->id}/status")->assertRedirect('/login');
        $this->delete("/admin/ponds/{$pond->id}")->assertRedirect('/login');
    }

    public function test_petugas_is_forbidden_from_every_admin_pond_route(): void
    {
        $pond = Pond::factory()->create();
        $petugas = $this->petugas();

        $this->actingAs($petugas)->get('/admin/ponds')->assertStatus(403);
        $this->actingAs($petugas)->get('/admin/ponds/create')->assertStatus(403);
        $this->actingAs($petugas)->post('/admin/ponds', ['name' => 'Kolam Uji'])->assertStatus(403);
        $this->actingAs($petugas)->get("/admin/ponds/{$pond->id}/edit")->assertStatus(403);
        $this->actingAs($petugas)->put("/admin/ponds/{$pond->id}", ['name' => 'Kolam Uji'])->assertStatus(403);
        $this->actingAs($petugas)->patch("/admin/ponds/{$pond->id}/status")->assertStatus(403);
        $this->actingAs($petugas)->delete("/admin/ponds/{$pond->id}")->assertStatus(403);

        $this->assertDatabaseHas('ponds', ['id' => $pond->id]);
    }

    public function test_admin_can_access_pond_management_pages(): void
    {
        Pond::factory()->create(['name' => 'Kolam Alpha']);
        $pond = Pond::factory()->create(['name' => 'Kolam Beta']);

        $this->actingAs($this->admin)->get('/admin/ponds')
            ->assertStatus(200)
            ->assertSee('Kelola Kolam')
            ->assertSee('Kolam Alpha')
            ->assertSee('Kolam Beta');

        $this->actingAs($this->admin)->get('/admin/ponds/create')
            ->assertStatus(200)
            ->assertSee('Tambah Kolam');

        $this->actingAs($this->admin)->get("/admin/ponds/{$pond->id}/edit")
            ->assertStatus(200)
            ->assertSee('Kolam Beta');
    }

    public function test_pond_admin_list_uses_wrapping_filters_touch_targets_and_confirm_dialog(): void
    {
        Pond::factory()->create(['name' => 'Kolam Audit']);

        $response = $this->actingAs($this->admin)->get('/admin/ponds');

        $response->assertOk();
        $response->assertSee('admin-list-count', false);
        $response->assertSee('flex-wrap', false);
        $response->assertSee('min-h-11', false);
        $response->assertSee('role="dialog" aria-modal="true"', false);
    }

    // ----------------------------------------------------------------
    // Daftar: pencarian, filter status, paginasi
    // ----------------------------------------------------------------

    public function test_pond_list_can_be_searched_by_name(): void
    {
        Pond::factory()->create(['name' => 'Kolam Alpha']);
        Pond::factory()->create(['name' => 'Kolam Beta']);

        $this->actingAs($this->admin)->get('/admin/ponds?q=Alpha')
            ->assertStatus(200)
            ->assertSee('Kolam Alpha')
            ->assertDontSee('Kolam Beta');
    }

    public function test_pond_list_can_be_filtered_by_active_status(): void
    {
        Pond::factory()->create(['name' => 'Kolam Aktif', 'is_active' => true]);
        Pond::factory()->create(['name' => 'Kolam Nonaktif', 'is_active' => false]);

        $this->actingAs($this->admin)->get('/admin/ponds?status=inactive')
            ->assertStatus(200)
            ->assertSee('Kolam Nonaktif')
            ->assertDontSee('Kolam Aktif');
    }

    public function test_pond_list_is_paginated(): void
    {
        Pond::factory()->count(12)->create();

        $response = $this->actingAs($this->admin)->get('/admin/ponds');

        $response->assertStatus(200);
        $response->assertViewHas('ponds', fn ($ponds) => $ponds->total() === 12 && $ponds->perPage() === 10);
    }

    // ----------------------------------------------------------------
    // Tambah kolam
    // ----------------------------------------------------------------

    public function test_admin_can_create_a_pond(): void
    {
        $response = $this->actingAs($this->admin)->post('/admin/ponds', [
            'name' => 'Kolam Baru',
            'location' => 'Blok D',
            'is_active' => '1',
        ]);

        $response->assertRedirect('/admin/ponds');
        $response->assertSessionHas('success');

        $this->assertDatabaseHas('ponds', [
            'name' => 'Kolam Baru',
            'location' => 'Blok D',
            'is_active' => true,
            'control_mode' => Pond::MODE_AUTO,
        ]);
    }

    public function test_create_pond_fails_validation_with_indonesian_messages(): void
    {
        $response = $this->actingAs($this->admin)->post('/admin/ponds', [
            'name' => '',
            'location' => str_repeat('x', 256),
        ]);

        $response->assertSessionHasErrors(['name', 'location']);
        $response->assertSessionHasErrors([
            'name' => 'Nama kolam wajib diisi.',
            'location' => 'Lokasi maksimal 255 karakter.',
        ]);

        $this->assertDatabaseCount('ponds', 0);
    }

    public function test_control_mode_cannot_be_changed_from_the_web_form(): void
    {
        $this->actingAs($this->admin)->post('/admin/ponds', [
            'name' => 'Kolam Auto',
            'control_mode' => Pond::MODE_MANUAL,
            'is_active' => '1',
        ]);

        $this->assertDatabaseHas('ponds', [
            'name' => 'Kolam Auto',
            'control_mode' => Pond::MODE_AUTO,
        ]);
    }

    // ----------------------------------------------------------------
    // Ubah kolam
    // ----------------------------------------------------------------

    public function test_admin_can_update_a_pond(): void
    {
        $pond = Pond::factory()->create(['name' => 'Nama Lama', 'control_mode' => Pond::MODE_AUTO]);

        $response = $this->actingAs($this->admin)->put("/admin/ponds/{$pond->id}", [
            'name' => 'Nama Baru',
            'location' => 'Blok E',
            'is_active' => '1',
            'control_mode' => Pond::MODE_MANUAL,
        ]);

        $response->assertRedirect('/admin/ponds');
        $response->assertSessionHas('success');

        $this->assertDatabaseHas('ponds', [
            'id' => $pond->id,
            'name' => 'Nama Baru',
            'location' => 'Blok E',
            'is_active' => true,
            'control_mode' => Pond::MODE_AUTO,
        ]);
    }

    public function test_update_pond_fails_validation(): void
    {
        $pond = Pond::factory()->create(['name' => 'Nama Awal']);

        $response = $this->actingAs($this->admin)->put("/admin/ponds/{$pond->id}", [
            'name' => '',
        ]);

        $response->assertSessionHasErrors('name');
        $this->assertDatabaseHas('ponds', ['id' => $pond->id, 'name' => 'Nama Awal']);
    }

    // ----------------------------------------------------------------
    // Ubah status aktif / nonaktif
    // ----------------------------------------------------------------

    public function test_admin_can_toggle_pond_active_status(): void
    {
        $pond = Pond::factory()->create(['is_active' => true]);

        $this->actingAs($this->admin)->patch("/admin/ponds/{$pond->id}/status")
            ->assertRedirect('/admin/ponds')
            ->assertSessionHas('success');

        $this->assertDatabaseHas('ponds', ['id' => $pond->id, 'is_active' => false]);

        $this->actingAs($this->admin)->patch("/admin/ponds/{$pond->id}/status")
            ->assertRedirect('/admin/ponds');

        $this->assertDatabaseHas('ponds', ['id' => $pond->id, 'is_active' => true]);
    }

    // ----------------------------------------------------------------
    // Hapus kolam
    // ----------------------------------------------------------------

    public function test_admin_can_delete_an_empty_pond(): void
    {
        $pond = Pond::factory()->create();

        $this->actingAs($this->admin)->delete("/admin/ponds/{$pond->id}")
            ->assertRedirect('/admin/ponds')
            ->assertSessionHas('success');

        $this->assertDatabaseMissing('ponds', ['id' => $pond->id]);
    }

    public function test_pond_with_device_cannot_be_deleted(): void
    {
        $pond = Pond::factory()->create();

        Device::create([
            'pond_id' => $pond->id,
            'name' => 'Node Sensor',
            'api_key_hash' => str_repeat('a', 64),
            'is_active' => true,
        ]);

        $response = $this->actingAs($this->admin)->delete("/admin/ponds/{$pond->id}");

        $response->assertRedirect('/admin/ponds');
        $response->assertSessionHas('error');
        $this->assertDatabaseHas('ponds', ['id' => $pond->id]);
    }

    public function test_pond_with_sensor_readings_cannot_be_deleted(): void
    {
        $pond = Pond::factory()->create();
        SensorReading::factory()->create(['pond_id' => $pond->id]);

        $response = $this->actingAs($this->admin)->delete("/admin/ponds/{$pond->id}");

        $response->assertRedirect('/admin/ponds');
        $response->assertSessionHas('error');
        $this->assertDatabaseHas('ponds', ['id' => $pond->id]);
    }
}
