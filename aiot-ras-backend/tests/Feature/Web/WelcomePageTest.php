<?php

namespace Tests\Feature\Web;

use App\Models\User;
use App\Support\SensorParameter;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

/**
 * Tahap B: halaman welcome publik. Statis, tanpa kueri basis data,
 * isi hanya yang sudah ada di sistem.
 */
class WelcomePageTest extends TestCase
{
    use RefreshDatabase;

    public function test_guest_sees_public_landing_page(): void
    {
        $response = $this->get('/');

        $response->assertStatus(200);
        $response->assertSee('Pantau kualitas air kolam nila secara langsung');
        $response->assertSee('lang="id"', false);
        $response->assertSee('<meta name="description"', false);
        $response->assertSee('href="'.route('login').'"', false);
        $response->assertSee('Lihat cara kerja');
    }

    public function test_landing_page_has_single_h1_and_landmarks(): void
    {
        $html = (string) $this->get('/')->getContent();

        $this->assertSame(1, substr_count($html, '<h1'), 'Halaman harus punya tepat satu <h1>');
        $this->assertStringContainsString('<header', $html);
        $this->assertStringContainsString('<main', $html);
        $this->assertStringContainsString('<footer', $html);
        $this->assertStringContainsString('<nav', $html);
        $this->assertStringContainsString('Lewati ke konten utama', $html);
    }

    public function test_landing_page_shows_logo_with_alt_text(): void
    {
        $response = $this->get('/');

        $response->assertSee('src="'.asset('images/logo.png').'"', false);
        $response->assertSee('alt="Logo AIoT RAS Monitoring Kolam"', false);
    }

    public function test_landing_page_lists_six_parameters_from_sensor_parameter(): void
    {
        $response = $this->get('/');

        foreach (SensorParameter::all() as $parameter) {
            $response->assertSee(SensorParameter::label($parameter));
            $response->assertSee(SensorParameter::unit($parameter));
        }
    }

    public function test_landing_page_lists_five_status_chips(): void
    {
        $response = $this->get('/');

        foreach (['Normal', 'Waspada', 'Bahaya', 'Offline', 'Belum ada data'] as $label) {
            $response->assertSee($label);
        }

        $html = (string) $response->getContent();
        $this->assertStringContainsString('role="status"', $html);
    }

    public function test_landing_hero_previews_all_parameters_and_statuses_from_shared_components(): void
    {
        $html = (string) $this->get('/')->getContent();

        foreach (SensorParameter::all() as $parameter) {
            $this->assertStringContainsString('data-testid="welcome-parameter-'.$parameter.'"', $html);
        }

        foreach (['normal', 'warning', 'danger', 'offline', 'no_data'] as $status) {
            $this->assertStringContainsString('data-testid="welcome-status-'.$status.'"', $html);
        }
    }

    public function test_authenticated_user_is_redirected_from_home_to_dashboard(): void
    {
        $user = User::factory()->create(['role' => User::ROLE_PETUGAS]);

        $this->actingAs($user)->get('/')->assertRedirect('/dashboard');
    }

    public function test_landing_page_has_no_default_laravel_text_and_no_api_endpoints(): void
    {
        $response = $this->get('/');

        $response->assertDontSee('Laravel');
        $response->assertDontSee('/api/');
        $response->assertDontSee('cdn.');
    }

    public function test_landing_page_runs_zero_database_queries_for_guest(): void
    {
        DB::flushQueryLog();
        DB::enableQueryLog();

        $this->get('/')->assertStatus(200);

        $queries = DB::getQueryLog();
        DB::disableQueryLog();

        $this->assertCount(0, $queries, 'Halaman welcome tidak boleh menyentuh basis data');
    }

    public function test_landing_page_announces_unreleased_features_as_in_development(): void
    {
        $response = $this->get('/');

        $response->assertSee('Dalam pengembangan');
        $response->assertSee('Kontrol otomatis filtrasi RAS');
        $response->assertSee('Deteksi ikan sakit berbasis kamera');
    }

    public function test_landing_page_footer_names_the_academic_project(): void
    {
        $response = $this->get('/');

        $response->assertSee('Kelompok 5 AI OTY');
        $response->assertSee('Politeknik Negeri Subang');
        $response->assertSee('Proyek akademik');
    }

    public function test_landing_page_declares_theme_colour_and_reduced_motion_support(): void
    {
        $response = $this->get('/');

        $response->assertSee('name="theme-color" content="'.config('aiot.theme_color').'"', false);

        $css = (string) file_get_contents(resource_path('css/app.css'));
        $this->assertStringContainsString('prefers-reduced-motion', $css);
    }
}
