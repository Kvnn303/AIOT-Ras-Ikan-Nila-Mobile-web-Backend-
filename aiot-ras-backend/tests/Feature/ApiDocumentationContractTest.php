<?php

namespace Tests\Feature;

use Illuminate\Support\Facades\Artisan;
use Tests\TestCase;

class ApiDocumentationContractTest extends TestCase
{
    public function test_openapi_operations_match_every_registered_v1_route(): void
    {
        Artisan::call('route:list', ['--path' => 'api/v1', '--json' => true]);
        $routes = json_decode(Artisan::output(), true, flags: JSON_THROW_ON_ERROR);
        $expected = [];

        foreach ($routes as $route) {
            foreach (explode('|', $route['method']) as $method) {
                if ($method !== 'HEAD') {
                    $expected[] = strtolower($method).' /'.$route['uri'];
                }
            }
        }

        $specPath = base_path('docs/openapi.yaml');
        $this->assertFileExists($specPath);
        $documented = [];
        $currentPath = null;

        foreach (file($specPath, FILE_IGNORE_NEW_LINES) as $line) {
            if (preg_match('/^  (\/api\/v1\/[^:]+):\s*$/', $line, $matches)) {
                $currentPath = $matches[1];

                continue;
            }

            if ($currentPath !== null && preg_match('/^    (get|post|put|patch|delete):\s*$/', $line, $matches)) {
                $documented[] = strtolower($matches[1]).' '.$currentPath;
            }
        }

        sort($expected);
        sort($documented);

        $this->assertSame($expected, $documented, 'OpenAPI dan route:list harus memuat pasangan verb/path yang sama.');
    }
}
