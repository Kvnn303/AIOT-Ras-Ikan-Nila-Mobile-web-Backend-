<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ApiDocumentationPageTest extends TestCase
{
    use RefreshDatabase;

    public function test_guest_is_redirected_to_login_and_petugas_is_forbidden(): void
    {
        config(['api_docs.enabled' => true]);

        $this->get('/docs/api')->assertRedirect('/login');

        $petugas = User::factory()->create(['role' => User::ROLE_PETUGAS]);
        $this->actingAs($petugas)->get('/docs/api')->assertForbidden();
    }

    public function test_admin_can_open_local_swagger_ui_and_fetch_openapi_document(): void
    {
        config(['api_docs.enabled' => true]);
        $admin = User::factory()->create(['role' => User::ROLE_ADMIN]);

        $page = $this->actingAs($admin)->get('/docs/api')->assertOk();
        $page->assertSee('Dokumentasi API v1');
        $page->assertSee('Authorize');
        $page->assertSee('Dokumentasi khusus admin');
        $page->assertSee('href="'.route('web.dashboard').'"', false);
        $page->assertSee('swagger-shell', false);
        preg_match_all('~https?://[^\s"\'<>]+~i', $page->getContent(), $absoluteUrls);
        foreach ($absoluteUrls[0] as $absoluteUrl) {
            $host = parse_url($absoluteUrl, PHP_URL_HOST);
            $this->assertContains($host, ['localhost', '127.0.0.1'], 'Halaman docs tidak boleh memuat host eksternal.');
        }

        $this->get('/docs/api/openapi.yaml')
            ->assertOk()
            ->assertHeader('Content-Type', 'text/yaml; charset=UTF-8')
            ->assertSee('openapi: 3.0.3');

        $this->get('/docs/api/assets/swagger-ui-bundle.js')->assertOk();
        $this->get('/docs/api/assets/swagger-ui.css')->assertOk();
    }

    public function test_disabled_api_documentation_returns_404(): void
    {
        config(['api_docs.enabled' => false]);
        $admin = User::factory()->create(['role' => User::ROLE_ADMIN]);

        $this->actingAs($admin)->get('/docs/api')->assertNotFound();
        $this->get('/docs/api')->assertNotFound();
        $this->get('/docs/api/openapi.yaml')->assertNotFound();
        $this->get('/docs/api/assets/swagger-ui-bundle.js')->assertNotFound();
    }
}
