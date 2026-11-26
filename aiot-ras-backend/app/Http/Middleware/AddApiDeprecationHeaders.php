<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class AddApiDeprecationHeaders
{
    public function handle(Request $request, Closure $next): Response
    {
        $response = $next($request);
        $successor = '/api/v1/'.ltrim(substr($request->path(), strlen('api/')), '/');

        $response->headers->set('Deprecation', 'true');
        $response->headers->set('Link', '<'.$successor.'>; rel=successor-version');

        return $response;
    }
}
