<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class UserCrudTest extends TestCase
{
    use RefreshDatabase;

    public function test_unauthenticated_user_cannot_access_users_endpoint(): void
    {
        $response = $this->getJson('/api/users');

        $response->assertStatus(401)
            ->assertJson([
                'message' => 'Unauthenticated.',
            ]);
    }

    public function test_petugas_cannot_access_users_endpoint_returns_403(): void
    {
        $petugas = User::factory()->create([
            'role' => User::ROLE_PETUGAS,
            'is_active' => true,
        ]);

        $response = $this->actingAs($petugas)->getJson('/api/users');

        $response->assertStatus(403)
            ->assertJson([
                'message' => 'Akses ditolak.',
            ]);
    }

    public function test_admin_can_list_users_with_pagination(): void
    {
        $admin = User::factory()->admin()->create();
        User::factory()->count(3)->create();

        $response = $this->actingAs($admin)->getJson('/api/users');

        $response->assertStatus(200)
            ->assertJsonStructure([
                'data' => [
                    '*' => [
                        'id',
                        'name',
                        'email',
                        'role',
                        'is_active',
                        'created_at',
                        'updated_at',
                    ],
                ],
                'links',
                'meta' => [
                    'current_page',
                    'total',
                ],
            ]);
    }

    public function test_admin_can_filter_users_by_role_and_search(): void
    {
        $admin = User::factory()->admin()->create();
        User::factory()->create([
            'name' => 'Ahmad Teknisi',
            'email' => 'ahmad@ras.local',
            'role' => User::ROLE_PETUGAS,
        ]);
        User::factory()->create([
            'name' => 'Siti Supervisor',
            'email' => 'siti@ras.local',
            'role' => User::ROLE_ADMIN,
        ]);

        // Filter role
        $roleResponse = $this->actingAs($admin)->getJson('/api/users?role=petugas');
        $roleResponse->assertStatus(200);
        $this->assertTrue(collect($roleResponse->json('data'))->every(fn ($u) => $u['role'] === 'petugas'));

        // Filter search
        $searchResponse = $this->actingAs($admin)->getJson('/api/users?search=Ahmad');
        $searchResponse->assertStatus(200);
        $this->assertEquals(1, count($searchResponse->json('data')));
        $this->assertEquals('Ahmad Teknisi', $searchResponse->json('data.0.name'));

        // Query array defensif (mencegah TypeError jika client mengirimkan array)
        $arrayQueryResponse = $this->actingAs($admin)->getJson('/api/users?role[]=admin&search[]=test');
        $arrayQueryResponse->assertStatus(200);
    }

    public function test_admin_can_create_user_returns_201_without_password_in_response(): void
    {
        $admin = User::factory()->admin()->create();

        $payload = [
            'name' => 'Operator Baru',
            'email' => 'operator@ras.local',
            'password' => 'secret12345',
            'role' => User::ROLE_PETUGAS,
            'is_active' => true,
        ];

        $response = $this->actingAs($admin)->postJson('/api/users', $payload);

        $response->assertStatus(201)
            ->assertJsonStructure([
                'data' => [
                    'id',
                    'name',
                    'email',
                    'role',
                    'is_active',
                ],
            ])
            ->assertJson([
                'data' => [
                    'name' => 'Operator Baru',
                    'email' => 'operator@ras.local',
                    'role' => User::ROLE_PETUGAS,
                    'is_active' => true,
                ],
            ]);

        // Pastikan password tidak pernah tampil di respons JSON
        $this->assertArrayNotHasKey('password', $response->json('data'));
        $this->assertDatabaseHas('users', [
            'email' => 'operator@ras.local',
            'role' => User::ROLE_PETUGAS,
        ]);
    }

    public function test_create_user_with_duplicate_email_returns_422(): void
    {
        $admin = User::factory()->admin()->create();
        User::factory()->create(['email' => 'existing@ras.local']);

        $response = $this->actingAs($admin)->postJson('/api/users', [
            'name' => 'Duplikat',
            'email' => 'existing@ras.local',
            'password' => 'secret12345',
            'role' => User::ROLE_PETUGAS,
        ]);

        $response->assertStatus(422)
            ->assertJsonValidationErrors(['email']);
    }

    public function test_create_user_with_invalid_role_returns_422(): void
    {
        $admin = User::factory()->admin()->create();

        $response = $this->actingAs($admin)->postJson('/api/users', [
            'name' => 'Role Salah',
            'email' => 'rolesalah@ras.local',
            'password' => 'secret12345',
            'role' => 'superadmin',
        ]);

        $response->assertStatus(422)
            ->assertJsonValidationErrors(['role']);
    }

    public function test_create_user_with_short_password_returns_422(): void
    {
        $admin = User::factory()->admin()->create();

        $response = $this->actingAs($admin)->postJson('/api/users', [
            'name' => 'Password Pendek',
            'email' => 'pendek@ras.local',
            'password' => '12345', // < 8 karakter
            'role' => User::ROLE_PETUGAS,
        ]);

        $response->assertStatus(422)
            ->assertJsonValidationErrors(['password']);
    }

    public function test_admin_can_show_user_returns_200(): void
    {
        $admin = User::factory()->admin()->create();
        $target = User::factory()->create(['name' => 'Target Show']);

        $response = $this->actingAs($admin)->getJson("/api/users/{$target->id}");

        $response->assertStatus(200)
            ->assertJson([
                'data' => [
                    'id' => $target->id,
                    'name' => 'Target Show',
                ],
            ]);

        $this->assertArrayNotHasKey('password', $response->json('data'));
    }

    public function test_show_non_existent_user_returns_404_json(): void
    {
        $admin = User::factory()->admin()->create();

        $response = $this->actingAs($admin)->getJson('/api/users/99999');

        $response->assertStatus(404)
            ->assertJson([
                'message' => 'Resource tidak ditemukan.',
            ]);
    }

    public function test_admin_can_update_user_returns_200(): void
    {
        $admin = User::factory()->admin()->create();
        $target = User::factory()->create([
            'name' => 'Nama Lama',
            'role' => User::ROLE_PETUGAS,
        ]);

        $response = $this->actingAs($admin)->putJson("/api/users/{$target->id}", [
            'name' => 'Nama Baru',
            'role' => User::ROLE_ADMIN,
        ]);

        $response->assertStatus(200)
            ->assertJson([
                'data' => [
                    'id' => $target->id,
                    'name' => 'Nama Baru',
                    'role' => User::ROLE_ADMIN,
                ],
            ]);

        $this->assertDatabaseHas('users', [
            'id' => $target->id,
            'name' => 'Nama Baru',
            'role' => User::ROLE_ADMIN,
        ]);
    }

    public function test_update_user_ignoring_own_email_does_not_fail_unique_validation(): void
    {
        $admin = User::factory()->admin()->create();
        $target = User::factory()->create(['email' => 'tetap@ras.local']);

        $response = $this->actingAs($admin)->putJson("/api/users/{$target->id}", [
            'email' => 'tetap@ras.local',
            'name' => 'Nama Diubah',
        ]);

        $response->assertStatus(200);
    }

    public function test_admin_cannot_deactivate_own_account_returns_422(): void
    {
        $admin = User::factory()->admin()->create();

        $response = $this->actingAs($admin)->putJson("/api/users/{$admin->id}", [
            'is_active' => false,
        ]);

        $response->assertStatus(422)
            ->assertJsonValidationErrors(['is_active']);
    }

    public function test_admin_cannot_demote_own_role_returns_422(): void
    {
        $admin = User::factory()->admin()->create();

        $response = $this->actingAs($admin)->putJson("/api/users/{$admin->id}", [
            'role' => User::ROLE_PETUGAS,
        ]);

        $response->assertStatus(422)
            ->assertJsonValidationErrors(['role']);
    }

    public function test_admin_can_delete_user_returns_200(): void
    {
        $admin = User::factory()->admin()->create();
        $target = User::factory()->create();

        $response = $this->actingAs($admin)->deleteJson("/api/users/{$target->id}");

        $response->assertStatus(200)
            ->assertJson([
                'message' => 'Pengguna berhasil dihapus.',
            ]);

        $this->assertDatabaseMissing('users', ['id' => $target->id]);
    }

    public function test_admin_cannot_delete_own_account_returns_422(): void
    {
        $admin = User::factory()->admin()->create();

        $response = $this->actingAs($admin)->deleteJson("/api/users/{$admin->id}");

        $response->assertStatus(422)
            ->assertJsonValidationErrors(['user']);

        $this->assertDatabaseHas('users', ['id' => $admin->id]);
    }

    public function test_deactivated_user_tokens_are_revoked_and_cannot_be_used(): void
    {
        $admin = User::factory()->admin()->create();
        $petugas = User::factory()->create([
            'role' => User::ROLE_PETUGAS,
            'is_active' => true,
        ]);

        $token = $petugas->createToken('petugas_token')->plainTextToken;

        // Buktikan token bekerja sebelum dinonaktifkan
        $beforeResponse = $this->withHeader('Authorization', 'Bearer '.$token)->getJson('/api/me');
        $beforeResponse->assertStatus(200);

        // Admin menonaktifkan petugas
        $updateResponse = $this->actingAs($admin)->putJson("/api/users/{$petugas->id}", [
            'is_active' => false,
        ]);
        $updateResponse->assertStatus(200);

        // Reset auth guards dari actingAs($admin) agar request berikutnya menggunakan token
        auth()->forgetGuards();

        // Token yang dipegang petugas harus sudah dicabut sehingga ditolak 401
        $afterResponse = $this->withHeader('Authorization', 'Bearer '.$token)->getJson('/api/me');
        $afterResponse->assertStatus(401);
    }
}
