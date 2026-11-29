<?php

namespace Tests\Feature\Web;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Socialite\Contracts\Provider;
use Laravel\Socialite\Contracts\User as SocialiteUser;
use Laravel\Socialite\Facades\Socialite;
use Mockery;
use Tests\TestCase;

class GoogleLoginTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config([
            'services.google.client_id' => 'client-test',
            'services.google.client_secret' => 'secret-test',
            'services.google.redirect' => 'http://localhost/auth/google/callback',
        ]);
    }

    public function test_login_page_offers_google_and_google_route_redirects_to_provider(): void
    {
        $this->get('/login')->assertOk()->assertSee('Masuk dengan Google');
        $provider = Mockery::mock(Provider::class);
        $provider->shouldReceive('redirect')->once()->andReturn(redirect('https://accounts.google.test/authorize'));
        Socialite::shouldReceive('driver')->with('google')->once()->andReturn($provider);

        $this->get('/auth/google')->assertRedirect('https://accounts.google.test/authorize');
    }

    public function test_google_callback_logs_in_only_existing_active_user(): void
    {
        $user = User::factory()->create(['email' => 'member@example.test', 'google_id' => null]);
        $socialUser = Mockery::mock(SocialiteUser::class);
        $socialUser->shouldReceive('getId')->andReturn('google-subject-web');
        $socialUser->shouldReceive('getEmail')->andReturn('member@example.test');
        $socialUser->shouldReceive('getName')->andReturn('Member Example');
        $socialUser->shouldReceive('getAvatar')->andReturn(null);
        $socialUser->shouldReceive('getNickname')->andReturn(null);
        $socialUser->shouldReceive('getRaw')->andReturn(['sub' => 'google-subject-web', 'email_verified' => true]);
        $provider = Mockery::mock(Provider::class);
        $provider->shouldReceive('user')->once()->andReturn($socialUser);
        Socialite::shouldReceive('driver')->with('google')->once()->andReturn($provider);

        $this->get('/auth/google/callback')->assertRedirect('/dashboard');
        $this->assertAuthenticatedAs($user);
        $this->assertSame('google-subject-web', $user->fresh()->google_id);
    }

    public function test_google_callback_rejects_unknown_user_with_generic_message(): void
    {
        $socialUser = Mockery::mock(SocialiteUser::class);
        $socialUser->shouldReceive('getId')->andReturn('google-subject-web');
        $socialUser->shouldReceive('getEmail')->andReturn('unknown@example.test');
        $socialUser->shouldReceive('getRaw')->andReturn(['sub' => 'google-subject-web', 'email_verified' => true]);
        $provider = Mockery::mock(Provider::class);
        $provider->shouldReceive('user')->once()->andReturn($socialUser);
        Socialite::shouldReceive('driver')->with('google')->once()->andReturn($provider);

        $this->get('/auth/google/callback')->assertRedirect('/login')->assertSessionHasErrors([
            'email' => 'Akun Google ini tidak diizinkan masuk.',
        ]);
        $this->assertGuest();
    }

    public function test_password_login_can_be_disabled_for_web(): void
    {
        config(['auth.password_login_enabled' => false]);
        $this->post('/login', ['email' => 'member@example.test', 'password' => 'password'])
            ->assertSessionHasErrors(['email' => 'Login dengan email dan kata sandi dinonaktifkan.']);
    }
}
