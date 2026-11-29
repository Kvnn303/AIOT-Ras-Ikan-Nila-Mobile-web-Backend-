<?php

namespace Tests\Feature\Api;

use App\Contracts\GoogleIdTokenVerifier;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\RateLimiter;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\Support\FakeGoogleIdTokenVerifier;
use Tests\TestCase;

class GoogleLoginTest extends TestCase
{
    use RefreshDatabase;

    private FakeGoogleIdTokenVerifier $verifier;

    protected function setUp(): void
    {
        parent::setUp();
        config(['services.google.allowed_audiences' => ['mobile-test']]);
        $this->verifier = new FakeGoogleIdTokenVerifier;
        $this->app->instance(GoogleIdTokenVerifier::class, $this->verifier);
    }

    public function test_google_login_returns_same_success_shape_as_password_login(): void
    {
        User::factory()->create(['email' => 'member@example.test']);
        $this->verifier->claims = $this->claims();

        $this->postJson('/api/v1/auth/google', ['id_token' => 'fake-id-token'])
            ->assertOk()
            ->assertJsonStructure(['token', 'user' => ['id', 'name', 'email', 'role', 'is_active']]);
    }

    public function test_invalid_google_token_has_generic_standard_error_without_token_echo(): void
    {
        $this->postJson('/api/v1/auth/google', ['id_token' => 'private-test-token'])
            ->assertUnauthorized()
            ->assertJson(['message' => 'Akun Google ini tidak diizinkan masuk.', 'code' => 'unauthenticated'])
            ->assertDontSee('private-test-token');
    }

    #[DataProvider('invalidClaims')]
    public function test_each_invalid_claim_is_rejected_generically(string $case, array $overrides): void
    {
        User::factory()->create(['email' => 'member@example.test']);
        $this->verifier->claims = $this->claims($overrides);

        $this->postJson('/api/v1/auth/google', ['id_token' => 'fake-id-token'])
            ->assertUnauthorized()
            ->assertJson(['message' => 'Akun Google ini tidak diizinkan masuk.', 'code' => 'unauthenticated']);
    }

    public function test_email_match_with_a_different_linked_google_id_is_rejected_and_recorded(): void
    {
        $user = User::factory()->create([
            'email' => 'member@example.test',
            'google_id' => 'previous-google-subject',
        ]);
        $this->verifier->claims = $this->claims();

        $this->postJson('/api/v1/auth/google', ['id_token' => 'fake-id-token'])
            ->assertUnauthorized()
            ->assertJson(['message' => 'Akun Google ini tidak diizinkan masuk.', 'code' => 'unauthenticated']);

        $this->assertSame('previous-google-subject', $user->fresh()->google_id);
        $this->assertDatabaseHas('auth_events', [
            'user_id' => $user->id,
            'email_hash' => hash('sha256', 'member@example.test'),
            'method' => 'api_google',
            'outcome' => 'denied',
        ]);
    }

    public static function invalidClaims(): array
    {
        return [
            'audience' => ['audience', ['aud' => 'other-test']],
            'issuer' => ['issuer', ['iss' => 'accounts.other.test']],
            'expiration' => ['expiration', ['exp' => 1]],
            'email verification' => ['email verification', ['email_verified' => false]],
            'email' => ['email', ['email' => '']],
        ];
    }

    public function test_google_login_validates_id_token(): void
    {
        $this->postJson('/api/v1/auth/google', [])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('id_token')
            ->assertJsonPath('code', 'validation_error');
    }

    public function test_google_login_uses_the_five_per_minute_login_limiter(): void
    {
        RateLimiter::clear('127.0.0.1|');
        for ($attempt = 0; $attempt < 5; $attempt++) {
            $this->postJson('/api/v1/auth/google', ['id_token' => 'fake-id-token'])->assertUnauthorized();
        }

        $this->postJson('/api/v1/auth/google', ['id_token' => 'fake-id-token'])
            ->assertStatus(429)
            ->assertJsonPath('code', 'throttled');
    }

    public function test_password_login_can_be_disabled_without_affecting_google_login(): void
    {
        config(['auth.password_login_enabled' => false]);
        User::factory()->create(['email' => 'member@example.test']);
        $this->verifier->claims = $this->claims();

        $this->postJson('/api/v1/login', ['email' => 'member@example.test', 'password' => 'password'])
            ->assertForbidden()
            ->assertJsonPath('message', 'Login dengan email dan kata sandi dinonaktifkan.');
        $this->postJson('/api/v1/auth/google', ['id_token' => 'fake-id-token'])->assertOk();
    }

    private function claims(array $overrides = []): array
    {
        return array_replace([
            'sub' => 'google-subject-1',
            'email' => 'member@example.test',
            'email_verified' => true,
            'aud' => 'mobile-test',
            'iss' => 'accounts.google.com',
            'exp' => now()->addMinutes(5)->timestamp,
        ], $overrides);
    }
}
