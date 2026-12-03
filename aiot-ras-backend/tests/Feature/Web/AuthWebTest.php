<?php

namespace Tests\Feature\Web;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AuthWebTest extends TestCase
{
    use RefreshDatabase;

    // ----------------------------------------------------------------
    // Halaman Login
    // ----------------------------------------------------------------

    public function test_login_page_is_accessible_as_guest(): void
    {
        $response = $this->get('/login');
        $response->assertStatus(200);
        $response->assertSee('Masuk');
    }

    public function test_login_form_obeys_password_flag_and_preserves_google_route(): void
    {
        config([
            'auth.password_login_enabled' => true,
            'services.google.client_id' => 'test-client-id',
            'services.google.client_secret' => 'test-client-secret',
            'services.google.redirect' => 'http://localhost/auth/google/callback',
        ]);

        $enabled = $this->get('/login')->assertOk();
        $enabled->assertSee('name="email"', false)
            ->assertSee('id="email"', false)
            ->assertSee('autocomplete="username"', false)
            ->assertSee('name="password"', false)
            ->assertSee('id="password"', false)
            ->assertSee('autocomplete="current-password"', false)
            ->assertSeeInOrder(['Masuk dengan Google', 'atau', 'Alamat email', 'Kata sandi'])
            ->assertSee('href="'.route('auth.google.redirect').'"', false);

        config(['auth.password_login_enabled' => false]);

        $disabled = $this->get('/login')->assertOk();
        $disabled->assertDontSee('name="password"', false)
            ->assertSee('Masuk dengan email dan kata sandi dinonaktifkan', false)
            ->assertSee('href="'.route('auth.google.redirect').'"', false);
    }

    public function test_login_interaction_markup_keeps_progressive_enhancement_and_accessibility_hooks(): void
    {
        config([
            'auth.password_login_enabled' => true,
            'services.google.client_id' => 'test-client-id',
            'services.google.client_secret' => 'test-client-secret',
            'services.google.redirect' => 'http://localhost/auth/google/callback',
        ]);

        $this->get('/login')->assertOk()
            ->assertSee('data-login-form', false)
            ->assertSee('data-password-toggle', false)
            ->assertSee('aria-pressed="false"', false)
            ->assertSee('aria-label="Tampilkan kata sandi"', false)
            ->assertSee('data-caps-lock-warning', false)
            ->assertSee('aria-live="polite"', false)
            ->assertSee('data-login-email-error', false)
            ->assertSee('data-login-password-error', false)
            ->assertSee('data-login-submit', false)
            ->assertSee('data-google-login', false)
            ->assertSee('href="'.route('auth.google.redirect').'"', false)
            ->assertDontSee('novalidate', false);
    }

    public function test_logout_confirmation_markup_preserves_post_and_csrf(): void
    {
        $user = User::factory()->create();

        $this->actingAs($user)->get('/dashboard')->assertOk()
            ->assertSee('action="'.route('logout').'"', false)
            ->assertSee('method="POST"', false)
            ->assertSee('name="_token"', false)
            ->assertSee('data-logout-confirm-trigger', false)
            ->assertSee('data-logout-confirm-dialog', false)
            ->assertSee('Keluar dari akun?')
            ->assertSee('Batal')
            ->assertSee('data-logout-confirm', false);
    }

    public function test_logout_flashes_success_message_on_login_page(): void
    {
        $user = User::factory()->create();

        $this->actingAs($user)->post('/logout')
            ->assertRedirect('/login')
            ->assertSessionHas('status', 'Anda telah keluar.');

        $this->get('/login')->assertOk()
            ->assertSee('Anda telah keluar.')
            ->assertSee('data-flash-toast', false);
    }

    public function test_session_expired_error_page_has_login_action(): void
    {
        $this->view('errors.419')
            ->assertSee('Sesi berakhir')
            ->assertSee('Masuk lagi')
            ->assertSee('href="'.route('login').'"', false);
    }

    public function test_guest_is_redirected_to_login_from_dashboard(): void
    {
        $this->get('/dashboard')->assertRedirect('/login');
    }

    public function test_guest_is_redirected_to_login_from_ponds(): void
    {
        $this->get('/ponds')->assertRedirect('/login');
    }

    public function test_guest_is_redirected_to_login_from_history(): void
    {
        $this->get('/history')->assertRedirect('/login');
    }

    public function test_guest_is_redirected_to_login_from_alerts(): void
    {
        $this->get('/alerts')->assertRedirect('/login');
    }

    // ----------------------------------------------------------------
    // Login berhasil
    // ----------------------------------------------------------------

    public function test_petugas_can_login_and_is_redirected_to_dashboard(): void
    {
        $user = User::factory()->create([
            'email' => 'petugas@ras.local',
            'password' => 'password123',
            'role' => User::ROLE_PETUGAS,
            'is_active' => true,
        ]);

        $response = $this->post('/login', [
            'email' => 'petugas@ras.local',
            'password' => 'password123',
        ]);

        $response->assertRedirect('/dashboard');
        $this->assertAuthenticatedAs($user);
    }

    public function test_admin_can_login_and_is_redirected_to_dashboard(): void
    {
        $admin = User::factory()->admin()->create([
            'email' => 'admin@ras.local',
            'password' => 'password123',
        ]);

        $response = $this->post('/login', [
            'email' => 'admin@ras.local',
            'password' => 'password123',
        ]);

        $response->assertRedirect('/dashboard');
        $this->assertAuthenticatedAs($admin);
    }

    // ----------------------------------------------------------------
    // Login gagal
    // ----------------------------------------------------------------

    public function test_login_fails_with_wrong_password(): void
    {
        User::factory()->create([
            'email' => 'petugas@ras.local',
            'password' => 'password123',
        ]);

        $response = $this->post('/login', [
            'email' => 'petugas@ras.local',
            'password' => 'salah',
        ]);

        $response->assertSessionHasErrors('email');
        $this->assertGuest();
    }

    public function test_login_fails_with_inactive_account(): void
    {
        User::factory()->create([
            'email' => 'inactive@ras.local',
            'password' => 'password123',
            'is_active' => false,
        ]);

        $response = $this->post('/login', [
            'email' => 'inactive@ras.local',
            'password' => 'password123',
        ]);

        $response->assertSessionHasErrors('email');
        $this->assertGuest();
    }

    public function test_login_fails_with_missing_fields(): void
    {
        $response = $this->post('/login', []);
        $response->assertSessionHasErrors(['email', 'password']);
        $this->assertGuest();
    }

    // ----------------------------------------------------------------
    // Logout
    // ----------------------------------------------------------------

    public function test_authenticated_user_can_logout(): void
    {
        $user = User::factory()->create();

        $this->actingAs($user)->post('/logout')->assertRedirect('/login');
        $this->assertGuest();
    }

    // ----------------------------------------------------------------
    // Throttle login (5 kali gagal per menit)
    // ----------------------------------------------------------------

    public function test_login_throttled_after_5_failed_attempts(): void
    {
        User::factory()->create(['email' => 'x@ras.local', 'password' => 'pass']);

        for ($i = 0; $i < 5; $i++) {
            $this->post('/login', ['email' => 'x@ras.local', 'password' => 'salah']);
        }

        $response = $this->post('/login', ['email' => 'x@ras.local', 'password' => 'salah']);
        $response->assertStatus(429);
    }
}
