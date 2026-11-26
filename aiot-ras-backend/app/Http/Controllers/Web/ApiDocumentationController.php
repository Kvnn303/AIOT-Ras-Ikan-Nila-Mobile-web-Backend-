<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use Illuminate\Http\Response;
use Illuminate\View\View;
use Symfony\Component\HttpFoundation\BinaryFileResponse;

class ApiDocumentationController extends Controller
{
    private const ASSETS = [
        'swagger-ui-bundle.js' => 'application/javascript; charset=UTF-8',
        'swagger-ui-standalone-preset.js' => 'application/javascript; charset=UTF-8',
        'swagger-ui.css' => 'text/css; charset=UTF-8',
        'favicon-32x32.png' => 'image/png',
    ];

    public function index(): View
    {
        return view('web.api-docs');
    }

    public function spec(): Response
    {
        return response(file_get_contents(base_path('docs/openapi.yaml')), 200, [
            'Content-Type' => 'text/yaml; charset=UTF-8',
            'Cache-Control' => 'private, no-store',
            'X-Content-Type-Options' => 'nosniff',
        ]);
    }

    public function asset(string $asset): BinaryFileResponse
    {
        abort_unless(array_key_exists($asset, self::ASSETS), 404);

        $path = base_path('node_modules/swagger-ui-dist/'.$asset);
        abort_unless(is_file($path), 404);

        return response()->file($path, [
            'Content-Type' => self::ASSETS[$asset],
            'Cache-Control' => 'private, max-age=3600',
            'X-Content-Type-Options' => 'nosniff',
        ]);
    }
}
