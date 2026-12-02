<?php

namespace Tests\Feature\Web;

use App\Models\Device;
use App\Models\Pond;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Tests\TestCase;

class AdminDeviceWebTest extends TestCase
{
    use RefreshDatabase;

    private User $admin;

    private Pond $pond;

    protected function setUp(): void
    {
        parent::setUp();

        $this->admin = User::factory()->admin()->create();
        $this->pond = Pond::factory()->create(['name' => 'Kolam Utama']);
    }

    private function petugas(): User
    {
        return User::factory()->create(['role' => User::ROLE_PETUGAS]);
    }

    private function makeDevice(string $name, Pond $pond, ?\DateTimeInterface $lastSeen = null): Device
    {
        return Device::create([
            'pond_id' => $pond->id,
            'name' => $name,
            'api_key_hash' => hash('sha256', Str::random(64)),
            'is_active' => true,
            'last_seen_at' => $lastSeen,
        ]);
    }

    // ----------------------------------------------------------------
    // Akses: tamu (guest), petugas, admin
    // ----------------------------------------------------------------

    public function test_guest_is_redirected_to_login_from_every_admin_device_route(): void
    {
        $device = $this->makeDevice('Node Tamu', $this->pond);

        $this->get('/admin/devices')->assertRedirect('/login');
        $this->get('/admin/devices/create')->assertRedirect('/login');
        $this->post('/admin/devices', ['name' => 'Node Uji'])->assertRedirect('/login');
        $this->get("/admin/devices/{$device->id}/edit")->assertRedirect('/login');
        $this->put("/admin/devices/{$device->id}", ['name' => 'Node Uji'])->assertRedirect('/login');
        $this->patch("/admin/devices/{$device->id}/status")->assertRedirect('/login');
        $this->post("/admin/devices/{$device->id}/rotate-key")->assertRedirect('/login');
        $this->delete("/admin/devices/{$device->id}")->assertRedirect('/login');
    }

    public function test_petugas_is_forbidden_from_every_admin_device_route(): void
    {
        $device = $this->makeDevice('Node Petugas', $this->pond);
        $petugas = $this->petugas();

        $this->actingAs($petugas)->get('/admin/devices')->assertStatus(403);
        $this->actingAs($petugas)->get('/admin/devices/create')->assertStatus(403);
        $this->actingAs($petugas)->post('/admin/devices', ['name' => 'Node Uji'])->assertStatus(403);
        $this->actingAs($petugas)->get("/admin/devices/{$device->id}/edit")->assertStatus(403);
        $this->actingAs($petugas)->put("/admin/devices/{$device->id}", ['name' => 'Node Uji'])->assertStatus(403);
        $this->actingAs($petugas)->patch("/admin/devices/{$device->id}/status")->assertStatus(403);
        $this->actingAs($petugas)->post("/admin/devices/{$device->id}/rotate-key")->assertStatus(403);
        $this->actingAs($petugas)->delete("/admin/devices/{$device->id}")->assertStatus(403);

        $this->assertDatabaseHas('devices', ['id' => $device->id]);
    }

    public function test_admin_can_access_device_pages_and_see_status(): void
    {
        $this->makeDevice('Node Online', $this->pond, now());
        $this->makeDevice('Node Offline', $this->pond, now()->subHour());

        $this->actingAs($this->admin)->get('/admin/devices')
            ->assertStatus(200)
            ->assertSee('Kelola Perangkat')
            ->assertSee('Node Online')
            ->assertSee('Node Offline')
            ->assertSee('Online')
            ->assertSee('Offline');

        $this->actingAs($this->admin)->get('/admin/devices/create')
            ->assertStatus(200)
            ->assertSee('Tambah Perangkat')
            ->assertSee('Kolam Utama');

        $device = Device::where('name', 'Node Online')->firstOrFail();

        $this->actingAs($this->admin)->get("/admin/devices/{$device->id}/edit")
            ->assertStatus(200)
            ->assertSee('Node Online');
    }

    public function test_device_admin_list_keeps_one_time_key_panel_and_accessible_actions(): void
    {
        $this->makeDevice('Node Audit', $this->pond);

        $response = $this->actingAs($this->admin)->get('/admin/devices');

        $response->assertOk();
        $response->assertSee('admin-list-count', false);
        $response->assertSee('flex-wrap', false);
        $response->assertSee('min-h-11', false);
        $response->assertSee('role="dialog" aria-modal="true"', false);
    }

    // ----------------------------------------------------------------
    // Daftar: pencarian, filter kolam, paginasi
    // ----------------------------------------------------------------

    public function test_device_list_can_be_searched_by_name(): void
    {
        $this->makeDevice('Node Alpha', $this->pond);
        $this->makeDevice('Node Beta', $this->pond);

        $this->actingAs($this->admin)->get('/admin/devices?q=Alpha')
            ->assertStatus(200)
            ->assertSee('Node Alpha')
            ->assertDontSee('Node Beta');
    }

    public function test_device_list_can_be_filtered_by_pond(): void
    {
        $otherPond = Pond::factory()->create(['name' => 'Kolam Lain']);

        $this->makeDevice('Node Kolam Utama', $this->pond);
        $this->makeDevice('Node Kolam Lain', $otherPond);

        $this->actingAs($this->admin)->get('/admin/devices?pond_id='.$this->pond->id)
            ->assertStatus(200)
            ->assertSee('Node Kolam Utama')
            ->assertDontSee('Node Kolam Lain');
    }

    public function test_device_list_is_paginated(): void
    {
        foreach (range(1, 12) as $index) {
            $this->makeDevice('Node '.$index, $this->pond);
        }

        $response = $this->actingAs($this->admin)->get('/admin/devices');

        $response->assertStatus(200);
        $response->assertViewHas('devices', fn ($devices) => $devices->total() === 12 && $devices->perPage() === 10);
    }

    // ----------------------------------------------------------------
    // Tambah perangkat + kunci sekali tampil
    // ----------------------------------------------------------------

    public function test_admin_can_create_device_and_key_is_stored_only_as_hash(): void
    {
        $response = $this->actingAs($this->admin)->post('/admin/devices', [
            'pond_id' => $this->pond->id,
            'name' => 'Node Baru',
            'is_active' => '1',
        ]);

        $response->assertRedirect('/admin/devices');
        $response->assertSessionHas('success');
        $response->assertSessionHas('device_api_key');

        $plainKey = session('device_api_key');
        $this->assertIsString($plainKey);
        $this->assertSame(64, strlen($plainKey));

        $device = Device::where('name', 'Node Baru')->firstOrFail();

        $this->assertSame(hash('sha256', $plainKey), $device->api_key_hash);
        $this->assertNotSame($plainKey, $device->api_key_hash);
        $this->assertDatabaseMissing('devices', ['api_key_hash' => $plainKey]);
    }

    public function test_device_key_is_shown_once_and_never_on_edit_page(): void
    {
        $response = $this->actingAs($this->admin)->post('/admin/devices', [
            'pond_id' => $this->pond->id,
            'name' => 'Node Sekali',
            'is_active' => '1',
        ]);

        $plainKey = session('device_api_key');
        $device = Device::where('name', 'Node Sekali')->firstOrFail();

        // Tampil pada kunjungan pertama setelah redirect (flash session).
        $this->actingAs($this->admin)->get('/admin/devices')
            ->assertStatus(200)
            ->assertSee($plainKey)
            ->assertSee('Simpan sekarang')
            ->assertSee('Salin');

        // Kunjungan berikutnya tidak lagi menampilkan kunci.
        $this->actingAs($this->admin)->get('/admin/devices')
            ->assertStatus(200)
            ->assertDontSee($plainKey);

        // Halaman edit tidak pernah menampilkan kunci maupun hash.
        $this->actingAs($this->admin)->get("/admin/devices/{$device->id}/edit")
            ->assertStatus(200)
            ->assertDontSee($plainKey)
            ->assertDontSee($device->api_key_hash);
    }

    public function test_create_device_fails_validation_with_indonesian_messages(): void
    {
        $response = $this->actingAs($this->admin)->post('/admin/devices', [
            'pond_id' => 99999,
            'name' => '',
        ]);

        $response->assertSessionHasErrors(['pond_id', 'name']);
        $response->assertSessionHasErrors([
            'pond_id' => 'Kolam yang dipilih tidak ditemukan.',
            'name' => 'Nama perangkat wajib diisi.',
        ]);

        $this->assertDatabaseCount('devices', 0);
    }

    // ----------------------------------------------------------------
    // Ubah perangkat & status
    // ----------------------------------------------------------------

    public function test_admin_can_update_device(): void
    {
        $device = $this->makeDevice('Nama Lama', $this->pond);
        $otherPond = Pond::factory()->create();

        $response = $this->actingAs($this->admin)->put("/admin/devices/{$device->id}", [
            'name' => 'Nama Baru',
            'pond_id' => $otherPond->id,
            'is_active' => '1',
        ]);

        $response->assertRedirect('/admin/devices');
        $response->assertSessionHas('success');

        $this->assertDatabaseHas('devices', [
            'id' => $device->id,
            'name' => 'Nama Baru',
            'pond_id' => $otherPond->id,
            'is_active' => true,
        ]);
    }

    public function test_admin_can_toggle_device_active_status(): void
    {
        $device = $this->makeDevice('Node Status', $this->pond);

        $this->actingAs($this->admin)->patch("/admin/devices/{$device->id}/status")
            ->assertRedirect('/admin/devices')
            ->assertSessionHas('success');

        $this->assertDatabaseHas('devices', ['id' => $device->id, 'is_active' => false]);

        $this->actingAs($this->admin)->patch("/admin/devices/{$device->id}/status")
            ->assertRedirect('/admin/devices');

        $this->assertDatabaseHas('devices', ['id' => $device->id, 'is_active' => true]);
    }

    // ----------------------------------------------------------------
    // Putar kunci: kunci lama langsung tidak berlaku
    // ----------------------------------------------------------------

    public function test_rotate_key_shows_new_key_once_and_invalidates_old_key(): void
    {
        $oldKey = Str::random(64);

        $device = Device::create([
            'pond_id' => $this->pond->id,
            'name' => 'Node Rotate',
            'api_key_hash' => hash('sha256', $oldKey),
            'is_active' => true,
        ]);

        $response = $this->actingAs($this->admin)->post("/admin/devices/{$device->id}/rotate-key");

        $response->assertRedirect('/admin/devices');
        $response->assertSessionHas('device_api_key');

        $newKey = session('device_api_key');
        $this->assertIsString($newKey);
        $this->assertNotSame($oldKey, $newKey);
        $this->assertSame(hash('sha256', $newKey), $device->fresh()->api_key_hash);

        // Kunci lama ditolak, kunci baru diterima oleh endpoint perangkat.
        $this->withHeader('X-Device-Key', $oldKey)
            ->postJson('/api/device/readings', ['ph' => 7.2])
            ->assertStatus(401);

        $this->withHeader('X-Device-Key', $newKey)
            ->postJson('/api/device/readings', ['ph' => 7.2])
            ->assertStatus(201);

        // Kunci baru tampil sekali di halaman daftar.
        $this->actingAs($this->admin)->get('/admin/devices')
            ->assertStatus(200)
            ->assertSee($newKey);

        $this->actingAs($this->admin)->get('/admin/devices')
            ->assertStatus(200)
            ->assertDontSee($newKey);
    }

    // ----------------------------------------------------------------
    // Hapus perangkat
    // ----------------------------------------------------------------

    public function test_admin_can_delete_device(): void
    {
        $device = $this->makeDevice('Node Hapus', $this->pond);

        $this->actingAs($this->admin)->delete("/admin/devices/{$device->id}")
            ->assertRedirect('/admin/devices')
            ->assertSessionHas('success');

        $this->assertDatabaseMissing('devices', ['id' => $device->id]);
    }
}
