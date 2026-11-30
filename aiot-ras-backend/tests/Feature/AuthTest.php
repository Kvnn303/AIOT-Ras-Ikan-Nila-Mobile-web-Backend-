<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AuthTest extends TestCase
{
    use RefreshDatabase;

    public function test_login_success_returns_token_and_user_without_password(): void
    {
        $user = User::factory()->create([
            'email' => 'petugas@ras.local',
            'password' => 'password123',
            'is_active' => true,
            'role' => User::ROLE_PETUGAS,
        ]);

        $response = $this->postJson('/api/login', [
            'email' => 'petugas@ras.local',
            'password' => 'password123',
        ]);

        $response->assertStatus(200)
            ->assertJsonStructure([
                'token',
                'user' => [
                    'id',
                    'name',
                    'email',
                    'role',
                    'is_active',
                    'email_verified_at',
                    'created_at',
                    'updated_at',
                ],
            ]);

        // Pastikan password tidak pernah muncul di respons
        $response->assertJsonMissing(['password' => 'password123']);
        $this->assertArrayNotHasKey('password', $response->json('user'));
    }

    public function test_login_wrong_password_returns_401(): void
    {
        User::factory()->create([
            'email' => 'petugas@ras.local',
            'password' => 'password123',
        ]);

        $response = $this->postJson('/api/login', [
            'email' => 'petugas@ras.local',
            'password' => 'wrong_password',
        ]);

        $response->assertStatus(401)
            ->assertJson([
                'message' => 'Kredensial tidak valid.',
            ]);
    }

    public function test_successful_password_login_records_login_time_and_method(): void
    {
        $user = User::factory()->create([
            'email' => 'login-metadata@ras.local',
            'password' => 'password123',
            'is_active' => true,
            'role' => User::ROLE_PETUGAS,
            'last_login_at' => null,
            'last_login_method' => null,
        ]);

        $this->postJson('/api/v1/login', [
            'email' => 'login-metadata@ras.local',
            'password' => 'password123',
        ])->assertOk();

        $this->assertNotNull($user->fresh()->last_login_at);
        $this->assertSame('password', $user->fresh()->last_login_method);
    }

    public function test_login_non_existent_email_returns_401(): void
    {
        $response = $this->postJson('/api/login', [
            'email' => 'nonexistent@ras.local',
            'password' => 'password123',
        ]);

        $response->assertStatus(401)
            ->assertJson([
                'message' => 'Kredensial tidak valid.',
            ]);
    }

    public function test_login_inactive_user_returns_403(): void
    {
        User::factory()->create([
            'email' => 'inactive@ras.local',
            'password' => 'password123',
            'is_active' => false,
        ]);

        $response = $this->postJson('/api/login', [
            'email' => 'inactive@ras.local',
            'password' => 'password123',
        ]);

        $response->assertStatus(403)
            ->assertJson([
                'message' => 'Akun dinonaktifkan.',
            ]);
    }

    public function test_login_validation_failure_returns_422(): void
    {
        $response = $this->postJson('/api/login', [
            'email' => 'not-an-email',
            'password' => '',
        ]);

        $response->assertStatus(422)
            ->assertJsonValidationErrors(['email', 'password']);
    }

    public function test_me_without_token_returns_401(): void
    {
        $response = $this->getJson('/api/me');

        $response->assertStatus(401)
            ->assertJson([
                'message' => 'Unauthenticated.',
            ]);
    }

    public function test_me_with_valid_token_returns_user_data_without_password(): void
    {
        $user = User::factory()->create([
            'name' => 'Budi Santoso',
            'email' => 'budi@ras.local',
            'role' => User::ROLE_PETUGAS,
        ]);

        $response = $this->actingAs($user)->getJson('/api/me');

        $response->assertStatus(200)
            ->assertJson([
                'id' => $user->id,
                'name' => 'Budi Santoso',
                'email' => 'budi@ras.local',
                'role' => User::ROLE_PETUGAS,
                'is_active' => true,
            ]);

        $this->assertArrayNotHasKey('password', $response->json());
    }

    public function test_logout_revokes_current_token(): void
    {
        $user = User::factory()->create();
        $token = $user->createToken('test_token')->plainTextToken;

        $response = $this->withHeader('Authorization', 'Bearer '.$token)
            ->postJson('/api/logout');

        $response->assertStatus(200)
            ->assertJson([
                'message' => 'Berhasil logout.',
            ]);

        $this->assertDatabaseCount('personal_access_tokens', 0);

        // Reset auth guard agar request berikutnya memvalidasi ulang token dari database
        auth()->forgetGuards();

        // Request berikutnya dengan token yang sama harus ditolak 401
        $subsequentResponse = $this->withHeader('Authorization', 'Bearer '.$token)
            ->getJson('/api/me');

        $subsequentResponse->assertStatus(401);
    }
}
