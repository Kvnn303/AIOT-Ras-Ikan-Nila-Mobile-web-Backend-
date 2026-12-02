<?php

namespace Tests\Feature\Web;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

/**
 * Tahap A: logo asli dipakai lewat komponen <x-logo> pada login, dasbor,
 * dan halaman 403 -- bukan ikon ikan SVG bawaan.
 */
class LogoTest extends TestCase
{
    use RefreshDatabase;

    private function logoFiles(): array
    {
        return [
            'login' => '/login',
            'dashboard' => '/dashboard',
        ];
    }

    public function test_logo_file_exists_with_three_by_two_ratio(): void
    {
        $path = public_path('images/logo.png');

        $this->assertFileExists($path);
        $this->assertGreaterThan(0, filesize($path));

        $size = getimagesize($path);
        $this->assertIsArray($size, 'Berkas logo harus berupa gambar yang bisa dibaca');
        $this->assertSame(1536, $size[0]);
        $this->assertSame(1024, $size[1]);
    }

    public function test_login_page_renders_logo_image_with_alt_text(): void
    {
        $response = $this->get('/login');

        $response->assertStatus(200);
        $response->assertSee('src="'.asset('images/logo.png').'"', false);
        $response->assertSee('alt="Logo AIoT RAS Monitoring Kolam"', false);
        $response->assertSee('object-contain', false);
        $response->assertSee('rounded-xl', false);
        $response->assertSee('border-border', false);
    }

    public function test_dashboard_renders_logo_in_sidebar(): void
    {
        $user = User::factory()->create(['role' => User::ROLE_PETUGAS]);

        $response = $this->actingAs($user)->get('/dashboard');

        $response->assertStatus(200);
        $response->assertSee('src="'.asset('images/logo.png').'"', false);
        $response->assertSee('alt="Logo AIoT RAS Monitoring Kolam"', false);
    }

    public function test_login_no_longer_renders_the_old_fish_badge(): void
    {
        // Potongan path SVG ikon ikan bawaan (x-icon name="fish") yang dulu
        // dipakai sebagai lencana teal di kepala kartu login.
        $fishPath = 'M6.5 12c.94-3.46 4.94-6 8.5-6';

        $login = (string) $this->get('/login')->getContent();

        $this->assertStringNotContainsString($fishPath, $login);
        $this->assertStringNotContainsString('bg-primary text-primary-contrast flex items-center justify-center', $login);
    }

    public function test_forbidden_page_renders_logo_instead_of_only_the_warning_box(): void
    {
        // Halaman 403 dirender lewat exception handler standar.
        $user = User::factory()->create(['role' => User::ROLE_PETUGAS]);

        $response = $this->actingAs($user)->get('/admin/users');

        $response->assertStatus(403);
        $response->assertSee('src="'.asset('images/logo.png').'"', false);
        $response->assertSee('alt="Logo AIoT RAS Monitoring Kolam"', false);
        $response->assertSee('hak akses');
        $response->assertDontSee('Forbidden');
        $response->assertDontSee('unauthorized');
    }

    public function test_forbidden_page_uses_shared_error_layout_and_return_action(): void
    {
        $user = User::factory()->create(['role' => User::ROLE_PETUGAS]);

        $this->actingAs($user)->get('/admin/users')
            ->assertStatus(403)
            ->assertSee('<main', false)
            ->assertSee('<h1', false)
            ->assertSee('Akses ditolak')
            ->assertSee('Kembali ke dasbor')
            ->assertSee('min-h-11', false);
    }

    public function test_layout_declares_favicon_and_theme_color(): void
    {
        $response = $this->get('/login');

        $response->assertSee('rel="icon"', false);
        $response->assertSee('type="image/png"', false);
        $response->assertSee('href="'.asset('images/logo.png').'"', false);
        $response->assertSee('name="theme-color" content="'.config('aiot.theme_color').'"', false);
    }
}
