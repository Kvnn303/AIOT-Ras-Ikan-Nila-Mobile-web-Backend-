<?php

namespace Tests\Feature;

use App\Contracts\GoogleIdTokenVerifier;
use App\Exceptions\GoogleAuthRejected;
use App\Models\AuthEvent;
use App\Models\User;
use App\Services\GoogleAuthService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\Support\FakeGoogleIdTokenVerifier;
use Tests\TestCase;

class GoogleAuthServiceTest extends TestCase
{
    use RefreshDatabase;

    private FakeGoogleIdTokenVerifier $verifier;

    protected function setUp(): void
    {
        parent::setUp();
        config(['services.google.allowed_audiences' => ['mobile-test', 'web-test']]);
        $this->verifier = new FakeGoogleIdTokenVerifier;
        $this->app->instance(GoogleIdTokenVerifier::class, $this->verifier);
    }

    public function test_verified_google_identity_links_and_authenticates_existing_active_user(): void
    {
        $user = User::factory()->create(['email' => 'existing@example.test', 'google_id' => null]);
        $this->verifier->claims = $this->claims();

        $authenticated = app(GoogleAuthService::class)->authenticateIdToken('fake-id-token');

        $this->assertSame($user->id, $authenticated->id);
        $this->assertSame('google-subject-1', $authenticated->fresh()->google_id);
        $this->assertSame('google', $authenticated->fresh()->last_login_method);
        $this->assertNotNull($authenticated->fresh()->last_login_at);
        $this->assertDatabaseHas('auth_events', [
            'user_id' => $user->id,
            'email_hash' => hash('sha256', 'existing@example.test'),
            'method' => 'api_google',
            'outcome' => 'success',
        ]);
    }

    public function test_existing_google_id_is_used_even_if_email_changes(): void
    {
        $user = User::factory()->create(['email' => 'old@example.test', 'google_id' => 'google-subject-1']);
        $this->verifier->claims = $this->claims(['email' => 'new@example.test']);

        $authenticated = app(GoogleAuthService::class)->authenticateIdToken('fake-id-token');

        $this->assertSame($user->id, $authenticated->id);
        $this->assertSame('old@example.test', $authenticated->email);
    }

    public function test_unregistered_inactive_unverified_and_unallowed_audience_are_generically_rejected(): void
    {
        $inactive = User::factory()->create(['email' => 'inactive@example.test', 'is_active' => false]);
        $cases = [
            $this->claims(['email' => 'unknown@example.test']),
            $this->claims(['email' => $inactive->email]),
            $this->claims(['email_verified' => false]),
            $this->claims(['aud' => 'wrong-test']),
        ];

        foreach ($cases as $claims) {
            $this->verifier->claims = $claims;
            try {
                app(GoogleAuthService::class)->authenticateIdToken('fake-id-token');
                $this->fail('Identitas yang tidak diizinkan seharusnya ditolak.');
            } catch (GoogleAuthRejected $exception) {
                $this->assertSame('Akun Google ini tidak diizinkan masuk.', $exception->getMessage());
            }
        }

        $this->assertSame(4, AuthEvent::query()->where('outcome', 'denied')->count());
    }

    public function test_multiple_allowed_audiences_are_matched_by_service(): void
    {
        $user = User::factory()->create(['email' => 'existing@example.test']);
        $this->verifier->claims = $this->claims(['aud' => 'web-test']);

        $this->assertSame($user->id, app(GoogleAuthService::class)->authenticateIdToken('fake-id-token')->id);
    }

    private function claims(array $overrides = []): array
    {
        return array_replace([
            'sub' => 'google-subject-1',
            'email' => 'existing@example.test',
            'email_verified' => true,
            'aud' => 'mobile-test',
            'iss' => 'https://accounts.google.com',
            'exp' => now()->addMinutes(5)->timestamp,
        ], $overrides);
    }
}
