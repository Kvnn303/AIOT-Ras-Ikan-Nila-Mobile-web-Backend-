<?php

use App\Http\Middleware\AddApiDeprecationHeaders;
use App\Http\Middleware\AuthenticateDevice;
use App\Http\Middleware\EnsureApiDocsEnabled;
use App\Http\Middleware\EnsureRole;
use App\Http\Middleware\Web\EnsureWebRole;
use Illuminate\Auth\Access\AuthorizationException;
use Illuminate\Auth\AuthenticationException;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Request;
use Illuminate\Routing\Exceptions\ThrottleRequestsException;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpKernel\Exception\AccessDeniedHttpException;
use Symfony\Component\HttpKernel\Exception\HttpExceptionInterface;
use Symfony\Component\HttpKernel\Exception\MethodNotAllowedHttpException;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        $middleware->statefulApi();
        $middleware->alias([
            'role' => EnsureRole::class,
            'role.web' => EnsureWebRole::class,
            'auth.device' => AuthenticateDevice::class,
            'api.deprecated' => AddApiDeprecationHeaders::class,
            'api.docs.enabled' => EnsureApiDocsEnabled::class,
        ]);
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        $exceptions->shouldRenderJsonWhen(function (Request $request, Throwable $e) {
            if ($request->is('api/*')) {
                return true;
            }

            return $request->expectsJson();
        });

        $exceptions->render(function (Throwable $e, Request $request) {
            if (! $request->is('api/*')) {
                return null;
            }

            $status = match (true) {
                $e instanceof ValidationException => 422,
                $e instanceof AuthenticationException => 401,
                $e instanceof AuthorizationException, $e instanceof AccessDeniedHttpException => 403,
                $e instanceof NotFoundHttpException => 404,
                $e instanceof ThrottleRequestsException => 429,
                $e instanceof MethodNotAllowedHttpException => 404,
                $e instanceof HttpExceptionInterface => $e->getStatusCode(),
                default => 500,
            };

            $code = match ($status) {
                401 => 'unauthenticated',
                403 => 'forbidden',
                404 => 'not_found',
                422 => 'validation_error',
                429 => 'throttled',
                default => 'server_error',
            };

            $message = match ($code) {
                'unauthenticated' => 'Unauthenticated.',
                'forbidden' => 'Akses ditolak.',
                'not_found' => 'Resource tidak ditemukan.',
                'validation_error' => $e->getMessage(),
                'throttled' => 'Terlalu banyak permintaan.',
                default => app()->hasDebugModeEnabled() ? $e->getMessage() : 'Terjadi kesalahan pada server.',
            };

            $body = ['message' => $message, 'code' => $code];

            if ($e instanceof ValidationException) {
                $body['errors'] = $e->errors();
            }

            $response = response()->json($body, $status);

            if ($request->is('api/*') && ! $request->is('api/v1/*')) {
                $successor = '/api/v1/'.ltrim(substr($request->path(), strlen('api/')), '/');
                $response->headers->set('Deprecation', 'true');
                $response->headers->set('Link', '<'.$successor.'>; rel=successor-version');
            }

            return $response;
        });
    })->create();
