<?php

namespace Tests\Feature\Api;

use App\Models\User;
use Carbon\Carbon;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class TokenExpirationTest extends TestCase
{
    use RefreshDatabase;

    public function test_sanctum_expiration_defaults_to_twelve_hours(): void
    {
        $this->assertSame(720, (int) config('sanctum.expiration'));
    }

    public function test_token_within_expiration_is_accepted(): void
    {
        $user = User::factory()->create(['role' => User::ROLE_PETUGAS]);
        $token = $user->createToken('uji-masa-berlaku')->plainTextToken;

        $this->withHeader('Authorization', 'Bearer '.$token)
            ->getJson('/api/v1/me')
            ->assertOk()
            ->assertJsonPath('email', $user->email);
    }

    public function test_expired_token_is_rejected(): void
    {
        $user = User::factory()->create(['role' => User::ROLE_PETUGAS]);
        $token = $user->createToken('uji-kedaluwarsa')->plainTextToken;

        Carbon::setTestNow(now()->addMinutes((int) config('sanctum.expiration') + 1));

        try {
            $this->withHeader('Authorization', 'Bearer '.$token)
                ->getJson('/api/v1/me')
                ->assertUnauthorized()
                ->assertJsonPath('code', 'unauthenticated');
        } finally {
            Carbon::setTestNow();
        }
    }
}
