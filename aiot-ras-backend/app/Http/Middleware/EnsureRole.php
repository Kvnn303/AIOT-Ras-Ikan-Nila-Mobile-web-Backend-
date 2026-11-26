<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class EnsureRole
{
    /**
     * Handle an incoming request.
     *
     * @param  Closure(Request): (Response)  $next
     */
    public function handle(Request $request, Closure $next, string ...$roles): Response
    {
        $user = $request->user();

        // 1. Tanpa pengguna terotentikasi -> 401 JSON
        if (! $user) {
            return response()->json([
                'message' => 'Unauthenticated.',
                'code' => 'unauthenticated',
            ], 401);
        }

        // 2. Pengguna tidak aktif -> 403 JSON
        if (! $user->is_active) {
            return response()->json([
                'message' => 'Akun dinonaktifkan.',
                'code' => 'forbidden',
            ], 403);
        }

        // 3. Role pengguna tidak ada dalam daftar parameter role yang diizinkan -> 403 JSON
        if (! empty($roles) && ! in_array($user->role, $roles, true)) {
            return response()->json([
                'message' => 'Akses ditolak.',
                'code' => 'forbidden',
            ], 403);
        }

        return $next($request);
    }
}
