<?php

namespace Tests\Feature\Web;

use App\Models\User;
use App\Services\UserService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;
use Tests\TestCase;

class AdminUserWebTest extends TestCase
{
    use RefreshDatabase;

    private User $admin;

    protected function setUp(): void
    {
        parent::setUp();

        $this->admin = User::factory()->admin()->create([
            'name' => 'Admin Utama',
            'email' => 'admin@ras.local',
        ]);
    }

    private function petugas(string $name = 'Petugas Uji', string $email = 'petugas@ras.local'): User
    {
        return User::factory()->create([
            'name' => $name,
            'email' => $email,
            'role' => User::ROLE_PETUGAS,
            'is_active' => true,
        ]);
    }

    private function insertDatabaseSession(User $user): string
    {
        $sessionId = 'testsession'.Str::random(24);

        DB::table('sessions')->insert([
            'id' => $sessionId,
            'user_id' => $user->id,
            'ip_address' => '127.0.0.1',
            'user_agent' => 'phpunit',
            'payload' => base64_encode(serialize([])),
            'last_activity' => now()->timestamp,
        ]);

        return $sessionId;
    }

    // ----------------------------------------------------------------
    // Akses: tamu (guest), petugas, admin
    // ----------------------------------------------------------------

    public function test_guest_is_redirected_to_login_from_every_admin_user_route(): void
    {
        $target = $this->petugas();

        $this->get('/admin/users')->assertRedirect('/login');
        $this->get('/admin/users/create')->assertRedirect('/login');
        $this->post('/admin/users', ['name' => 'Pengguna Uji'])->assertRedirect('/login');
        $this->get("/admin/users/{$target->id}/edit")->assertRedirect('/login');
        $this->put("/admin/users/{$target->id}", ['name' => 'Pengguna Uji'])->assertRedirect('/login');
        $this->patch("/admin/users/{$target->id}/status")->assertRedirect('/login');
        $this->patch("/admin/users/{$target->id}/password", ['password' => 'rahasia123'])->assertRedirect('/login');
        $this->delete("/admin/users/{$target->id}")->assertRedirect('/login');
    }

    public function test_petugas_is_forbidden_from_every_admin_user_route(): void
    {
        $petugas = $this->petugas();
        $target = $this->petugas('Target Petugas', 'target@ras.local');

        $this->actingAs($petugas)->get('/admin/users')->assertStatus(403);
        $this->actingAs($petugas)->get('/admin/users/create')->assertStatus(403);
        $this->actingAs($petugas)->post('/admin/users', ['name' => 'Pengguna Uji'])->assertStatus(403);
        $this->actingAs($petugas)->get("/admin/users/{$target->id}/edit")->assertStatus(403);
        $this->actingAs($petugas)->put("/admin/users/{$target->id}", ['name' => 'Pengguna Uji'])->assertStatus(403);
        $this->actingAs($petugas)->patch("/admin/users/{$target->id}/status")->assertStatus(403);
        $this->actingAs($petugas)->patch("/admin/users/{$target->id}/password", ['password' => 'rahasia123'])->assertStatus(403);
        $this->actingAs($petugas)->delete("/admin/users/{$target->id}")->assertStatus(403);

        $this->assertDatabaseHas('users', ['id' => $target->id]);
    }

    public function test_admin_can_access_user_pages(): void
    {
        $this->petugas('Ahmad Teknisi', 'ahmad@ras.local');

        $this->actingAs($this->admin)->get('/admin/users')
            ->assertStatus(200)
            ->assertSee('Kelola Pengguna')
            ->assertSee('Admin Utama')
            ->assertSee('Ahmad Teknisi')
            ->assertSee('Petugas');

        $this->actingAs($this->admin)->get('/admin/users/create')
            ->assertStatus(200)
            ->assertSee('Tambah Pengguna');

        $target = User::where('email', 'ahmad@ras.local')->firstOrFail();

        $this->actingAs($this->admin)->get("/admin/users/{$target->id}/edit")
            ->assertStatus(200)
            ->assertSee('Ahmad Teknisi')
            ->assertSee('Atur ulang kata sandi');
    }

    public function test_user_admin_list_shows_login_method_and_touch_sized_confirm_actions(): void
    {
        $this->petugas('Petugas Login', 'login@ras.local')->forceFill([
            'last_login_method' => 'password',
            'last_login_at' => now(),
        ])->save();

        $response = $this->actingAs($this->admin)->get('/admin/users');

        $response->assertOk();
        $response->assertSee('admin-list-count', false);
        $response->assertSee('Metode login');
        $response->assertSee('Kata sandi');
        $response->assertSee('min-h-11', false);
        $response->assertSee('role="dialog" aria-modal="true"', false);
    }

    public function test_password_reset_requires_an_accessible_confirmation_dialog(): void
    {
        $target = $this->petugas('Target Reset', 'reset@ras.local');

        $response = $this->actingAs($this->admin)->get("/admin/users/{$target->id}/edit");

        $response->assertOk();
        $response->assertSee('reset-password-confirm-dialog', false);
        $response->assertSee('aria-modal="true"', false);
        $response->assertSee('password_confirmation', false);
    }

    // ----------------------------------------------------------------
    // Daftar: pencarian, filter peran, paginasi
    // ----------------------------------------------------------------

    public function test_user_list_can_be_searched_by_name_or_email(): void
    {
        $this->petugas('Ahmad Teknisi', 'ahmad@ras.local');
        $this->petugas('Siti Operator', 'siti@ras.local');

        $this->actingAs($this->admin)->get('/admin/users?q=Ahmad')
            ->assertStatus(200)
            ->assertSee('Ahmad Teknisi')
            ->assertDontSee('Siti Operator');

        $this->actingAs($this->admin)->get('/admin/users?q=siti@ras.local')
            ->assertStatus(200)
            ->assertSee('Siti Operator')
            ->assertDontSee('Ahmad Teknisi');
    }

    public function test_user_list_can_be_filtered_by_role(): void
    {
        $this->petugas('Ahmad Teknisi', 'ahmad@ras.local');
        User::factory()->admin()->create(['name' => 'Siti Supervisor', 'email' => 'siti@ras.local']);

        $this->actingAs($this->admin)->get('/admin/users?role=petugas')
            ->assertStatus(200)
            ->assertSee('Ahmad Teknisi')
            ->assertDontSee('Siti Supervisor');
    }

    public function test_user_list_is_paginated(): void
    {
        foreach (range(1, 12) as $index) {
            $this->petugas('Petugas '.$index, 'petugas'.$index.'@ras.local');
        }

        $response = $this->actingAs($this->admin)->get('/admin/users');

        $response->assertStatus(200);
        // 12 petugas + 1 admin pada setUp
        $response->assertViewHas('users', fn ($users) => $users->total() === 13 && $users->perPage() === 10);
    }

    // ----------------------------------------------------------------
    // Tambah pengguna
    // ----------------------------------------------------------------

    public function test_admin_can_create_user_with_initial_password(): void
    {
        $response = $this->actingAs($this->admin)->post('/admin/users', [
            'name' => 'Operator Baru',
            'email' => 'operator@ras.local',
            'password' => 'rahasia12345',
            'role' => User::ROLE_PETUGAS,
            'is_active' => '1',
        ]);

        $response->assertRedirect('/admin/users');
        $response->assertSessionHas('success');

        $user = User::where('email', 'operator@ras.local')->firstOrFail();

        $this->assertSame('Operator Baru', $user->name);
        $this->assertSame(User::ROLE_PETUGAS, $user->role);
        $this->assertTrue($user->is_active);
        $this->assertTrue(Hash::check('rahasia12345', $user->password));
        $this->assertNotSame('rahasia12345', $user->password);
    }

    public function test_create_user_fails_validation_with_indonesian_messages(): void
    {
        $this->petugas('Email Dipakai', 'dipakai@ras.local');

        $response = $this->actingAs($this->admin)->post('/admin/users', [
            'name' => '',
            'email' => 'dipakai@ras.local',
            'password' => '123',
            'role' => 'superadmin',
        ]);

        $response->assertSessionHasErrors(['name', 'email', 'password', 'role']);
        $response->assertSessionHasErrors([
            'name' => 'Nama pengguna wajib diisi.',
            'email' => 'Email sudah digunakan pengguna lain.',
            'password' => 'Kata sandi minimal 8 karakter.',
            'role' => 'Peran tidak valid.',
        ]);
    }

    // ----------------------------------------------------------------
    // Ubah pengguna
    // ----------------------------------------------------------------

    public function test_admin_can_update_user_name_email_and_role(): void
    {
        $target = $this->petugas('Nama Lama', 'lama@ras.local');

        $response = $this->actingAs($this->admin)->put("/admin/users/{$target->id}", [
            'name' => 'Nama Baru',
            'email' => 'baru@ras.local',
            'role' => User::ROLE_ADMIN,
            'is_active' => '1',
        ]);

        $response->assertRedirect('/admin/users');
        $response->assertSessionHas('success');

        $this->assertDatabaseHas('users', [
            'id' => $target->id,
            'name' => 'Nama Baru',
            'email' => 'baru@ras.local',
            'role' => User::ROLE_ADMIN,
            'is_active' => true,
        ]);
    }

    public function test_admin_cannot_demote_own_role(): void
    {
        $response = $this->actingAs($this->admin)->put("/admin/users/{$this->admin->id}", [
            'name' => $this->admin->name,
            'email' => $this->admin->email,
            'role' => User::ROLE_PETUGAS,
            'is_active' => '1',
        ]);

        $response->assertSessionHasErrors(['role']);
        $this->assertDatabaseHas('users', ['id' => $this->admin->id, 'role' => User::ROLE_ADMIN]);
    }

    // ----------------------------------------------------------------
    // Pengaman: diri sendiri & admin terakhir
    // ----------------------------------------------------------------

    public function test_admin_cannot_deactivate_own_account_via_status_route(): void
    {
        $this->actingAs($this->admin)->patch("/admin/users/{$this->admin->id}/status")
            ->assertRedirect('/admin/users')
            ->assertSessionHas('error', 'Admin tidak dapat menonaktifkan akunnya sendiri.');

        $this->assertDatabaseHas('users', ['id' => $this->admin->id, 'is_active' => true]);
    }

    public function test_admin_cannot_deactivate_own_account_via_update_route(): void
    {
        $response = $this->actingAs($this->admin)->put("/admin/users/{$this->admin->id}", [
            'name' => $this->admin->name,
            'email' => $this->admin->email,
            'role' => User::ROLE_ADMIN,
            'is_active' => '0',
        ]);

        $response->assertSessionHasErrors(['is_active']);
        $this->assertDatabaseHas('users', ['id' => $this->admin->id, 'is_active' => true]);
    }

    public function test_admin_cannot_delete_own_account(): void
    {
        $this->actingAs($this->admin)->delete("/admin/users/{$this->admin->id}")
            ->assertRedirect('/admin/users')
            ->assertSessionHas('error', 'Admin tidak dapat menghapus akunnya sendiri.');

        $this->assertDatabaseHas('users', ['id' => $this->admin->id]);
    }

    public function test_last_admin_cannot_be_demoted_or_deleted(): void
    {
        $lastAdmin = $this->admin;
        $actor = $this->petugas();

        $service = app(UserService::class);

        try {
            $service->updateUser($lastAdmin, ['role' => User::ROLE_PETUGAS], $actor);
            $this->fail('Admin terakhir seharusnya tidak dapat diturunkan.');
        } catch (ValidationException $exception) {
            $this->assertArrayHasKey('role', $exception->errors());
        }

        $this->assertDatabaseHas('users', ['id' => $lastAdmin->id, 'role' => User::ROLE_ADMIN]);

        try {
            $service->deleteUser($lastAdmin, $actor);
            $this->fail('Admin terakhir seharusnya tidak dapat dihapus.');
        } catch (ValidationException $exception) {
            $this->assertArrayHasKey('user', $exception->errors());
        }

        $this->assertDatabaseHas('users', ['id' => $lastAdmin->id]);
    }

    public function test_admin_can_demote_another_admin_when_an_admin_remains(): void
    {
        $secondAdmin = User::factory()->admin()->create(['is_active' => true]);

        $response = $this->actingAs($this->admin)->put("/admin/users/{$secondAdmin->id}", [
            'name' => $secondAdmin->name,
            'email' => $secondAdmin->email,
            'role' => User::ROLE_PETUGAS,
            'is_active' => '1',
        ]);

        $response->assertRedirect('/admin/users');
        $this->assertDatabaseHas('users', ['id' => $secondAdmin->id, 'role' => User::ROLE_PETUGAS]);
    }

    // ----------------------------------------------------------------
    // Nonaktif & atur ulang kata sandi: cabut token dan sesi web
    // ----------------------------------------------------------------

    public function test_deactivation_revokes_sanctum_token_and_database_session(): void
    {
        config(['session.driver' => 'database']);

        $petugas = $this->petugas();
        $token = $petugas->createToken('petugas_token')->plainTextToken;
        $sessionId = $this->insertDatabaseSession($petugas);

        $this->withHeader('Authorization', 'Bearer '.$token)->getJson('/api/me')->assertStatus(200);

        $this->actingAs($this->admin)->patch("/admin/users/{$petugas->id}/status")
            ->assertRedirect('/admin/users')
            ->assertSessionHas('success');

        auth()->forgetGuards();

        $this->withHeader('Authorization', 'Bearer '.$token)->getJson('/api/me')->assertStatus(401);
        $this->assertDatabaseMissing('sessions', ['id' => $sessionId]);
        $this->assertDatabaseHas('users', ['id' => $petugas->id, 'is_active' => false]);
    }

    public function test_password_reset_revokes_token_session_and_stores_new_hash(): void
    {
        config(['session.driver' => 'database']);

        $petugas = $this->petugas();
        $token = $petugas->createToken('petugas_token')->plainTextToken;
        $sessionId = $this->insertDatabaseSession($petugas);

        $oldHash = $petugas->password;

        $response = $this->actingAs($this->admin)->patch("/admin/users/{$petugas->id}/password", [
            'password' => 'sandiBaru123',
            'password_confirmation' => 'sandiBaru123',
        ]);

        $response->assertRedirect("/admin/users/{$petugas->id}/edit");
        $response->assertSessionHas('success');

        $petugas->refresh();

        $this->assertNotSame($oldHash, $petugas->password);
        $this->assertTrue(Hash::check('sandiBaru123', $petugas->password));

        auth()->forgetGuards();

        $this->withHeader('Authorization', 'Bearer '.$token)->getJson('/api/me')->assertStatus(401);
        $this->assertDatabaseMissing('sessions', ['id' => $sessionId]);
    }

    public function test_password_reset_requires_matching_confirmation(): void
    {
        $petugas = $this->petugas();

        $response = $this->actingAs($this->admin)->patch("/admin/users/{$petugas->id}/password", [
            'password' => 'sandiBaru123',
            'password_confirmation' => 'bedaSekali123',
        ]);

        $response->assertSessionHasErrors(['password']);
        $this->assertTrue(Hash::check('password', $petugas->fresh()->password));
    }

    // ----------------------------------------------------------------
    // Jangan pernah tampilkan hash kata sandi
    // ----------------------------------------------------------------

    public function test_user_pages_never_display_password_hash(): void
    {
        $target = $this->petugas();
        $hash = $target->password;

        $this->actingAs($this->admin)->get('/admin/users')
            ->assertStatus(200)
            ->assertDontSee($hash);

        $this->actingAs($this->admin)->get("/admin/users/{$target->id}/edit")
            ->assertStatus(200)
            ->assertDontSee($hash);
    }
}
