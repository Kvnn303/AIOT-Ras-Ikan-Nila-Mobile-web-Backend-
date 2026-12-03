<?php

namespace Tests\Feature\Web;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

/**
 * Model 3D contoh dan bagian Lokasi pada halaman welcome.
 * Keduanya statis: tanpa kueri basis data dan tanpa panggilan API.
 */
class RasModelWelcomeTest extends TestCase
{
    use RefreshDatabase;

    public function test_welcome_shows_demo_model_with_every_device_point(): void
    {
        $response = $this->get('/');

        $response->assertStatus(200);
        $response->assertSee('Model 3D sistem');
        $response->assertSee('Mode contoh');
        $response->assertSee('data-ras-model', false);
        $response->assertSee('data-ras-model-canvas', false);

        $data = json_decode((string) file_get_contents(resource_path('js/ras-model-data.json')), true);

        $this->assertIsArray($data);
        $this->assertCount(23, $data['points']);

        foreach ($data['points'] as $point) {
            $response->assertSee('data-ras-point="'.$point['n'].'"', false);
            $response->assertSee($point['name']);
        }

        $html = (string) $response->getContent();
        $this->assertSame(23, substr_count($html, 'data-ras-point="'));
    }

    public function test_model_copy_hides_pin_numbers_thresholds_and_draft_wording(): void
    {
        $data = (string) file_get_contents(resource_path('js/ras-model-data.json'));
        $component = (string) file_get_contents(resource_path('views/components/ras-model.blade.php'));

        foreach ([$data, $component] as $contents) {
            $this->assertStringNotContainsString('GPIO', $contents);
            $this->assertStringNotContainsString('usulan', mb_strtolower($contents));
        }

        $this->assertStringNotContainsString('ambang', mb_strtolower($data));
        $this->assertStringContainsString('contoh', mb_strtolower($component));
        $this->assertStringContainsString('rancangan', mb_strtolower($component));
    }

    public function test_three_js_is_loaded_lazily_from_a_separate_module(): void
    {
        $app = (string) file_get_contents(resource_path('js/app.js'));
        $model = (string) file_get_contents(resource_path('js/ras-model.js'));
        $vite = (string) file_get_contents(base_path('vite.config.js'));

        $this->assertStringContainsString("import('./ras-model.js')", $app);
        $this->assertStringContainsString("'IntersectionObserver' in window", $app);
        $this->assertStringContainsString("import * as THREE from 'three'", $model);
        $this->assertStringNotContainsString('three', $app);
        $this->assertStringNotContainsString('ras-model.js', $vite);
    }

    public function test_model_module_measures_draw_calls_and_merges_static_geometry(): void
    {
        $model = (string) file_get_contents(resource_path('js/ras-model.js'));

        $this->assertStringContainsString('mergeStaticScene()', $model);
        $this->assertStringContainsString('BufferGeometryUtils.mergeBufferGeometries', $model);
        $this->assertStringContainsString('renderer.info.render.calls', $model);
        $this->assertStringContainsString('prefers-reduced-motion: reduce', $model);
        $this->assertStringContainsString('touch-action', (string) file_get_contents(resource_path('css/app.css')));
    }

    public function test_location_section_is_hidden_when_not_configured(): void
    {
        config([
            'site.location.name' => null,
            'site.location.lat' => null,
            'site.location.lon' => null,
        ]);

        $response = $this->get('/');

        $response->assertStatus(200);
        $response->assertDontSee('judul-lokasi', false);
        $response->assertDontSee('openstreetmap.org');
    }

    public function test_location_section_links_to_openstreetmap_when_configured(): void
    {
        config([
            'site.location.name' => 'Kolam Demo Politeknik',
            'site.location.lat' => '-6.55000',
            'site.location.lon' => '107.45000',
        ]);

        $response = $this->get('/');

        $response->assertStatus(200);
        $response->assertSee('judul-lokasi', false);
        $response->assertSee('Kolam Demo Politeknik');
        $response->assertSee('openstreetmap.org', false);
        $response->assertSee('mlat=-6.55000', false);
        $response->assertSee('mlon=107.45000', false);
        $response->assertSee('rel="noopener noreferrer"', false);
        $response->assertSee('target="_blank"', false);
    }

    public function test_location_without_coordinates_shows_name_only(): void
    {
        config([
            'site.location.name' => 'Kolam Demo',
            'site.location.lat' => null,
            'site.location.lon' => null,
        ]);

        $response = $this->get('/');

        $response->assertSee('Kolam Demo');
        $response->assertDontSee('openstreetmap.org');
    }

    public function test_model_and_location_do_not_call_the_api(): void
    {
        config([
            'site.location.name' => 'Kolam Demo',
            'site.location.lat' => '-6.55000',
            'site.location.lon' => '107.45000',
        ]);

        $html = (string) $this->get('/')->getContent();
        $model = (string) file_get_contents(resource_path('js/ras-model.js'));

        $this->assertStringNotContainsString('/api/', $html);
        $this->assertStringNotContainsString('fetch(', $model);
        $this->assertStringNotContainsString('axios', $model);
    }
}
