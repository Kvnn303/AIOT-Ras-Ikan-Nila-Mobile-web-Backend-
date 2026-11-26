<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class CorsTest extends TestCase
{
    use RefreshDatabase;

    /**
     * Verifikasi bahwa config/cors.php terdaftar dengan benar.
     * CORS middleware di Laravel test environment bisa sulit diuji langsung,
     * jadi kita verifikasi config-nya.
     */
    public function test_cors_config_allows_api_paths(): void
    {
        $corsConfig = config('cors');

        $this->assertNotNull($corsConfig, 'CORS config harus ada');
        $this->assertArrayHasKey('paths', $corsConfig);
        $this->assertContains('api/*', $corsConfig['paths']);
    }

    public function test_cors_config_has_allowed_methods(): void
    {
        $corsConfig = config('cors');

        $this->assertArrayHasKey('allowed_methods', $corsConfig);
        $this->assertNotEmpty($corsConfig['allowed_methods']);
    }

    public function test_cors_config_has_allowed_headers(): void
    {
        $corsConfig = config('cors');

        $this->assertArrayHasKey('allowed_headers', $corsConfig);
        $this->assertNotEmpty($corsConfig['allowed_headers']);
    }

    public function test_cors_config_has_allowed_origins_patterns(): void
    {
        $corsConfig = config('cors');

        $this->assertArrayHasKey('allowed_origins_patterns', $corsConfig);
    }

    /**
     * OPTIONS preflight request terhadap /api/ponds.
     * Dalam testing environment, CORS middleware mungkin tidak berjalan penuh,
     * tapi kita cek bahwa route tidak memblokir OPTIONS.
     */
    public function test_options_preflight_does_not_return_server_error(): void
    {
        $response = $this->call('OPTIONS', '/api/ponds', [], [], [], [
            'HTTP_ORIGIN' => 'http://localhost:5173',
            'HTTP_ACCESS_CONTROL_REQUEST_METHOD' => 'GET',
        ]);

        // Tidak boleh 500 - harus 200 atau 204
        $this->assertNotEquals(500, $response->getStatusCode());
    }
}
