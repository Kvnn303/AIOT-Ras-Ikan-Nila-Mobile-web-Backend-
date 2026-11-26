<?php

namespace App\Http\Middleware\Web;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Memeriksa role pengguna untuk rute web (HTML).
 * Berbeda dengan EnsureRole (API – JSON), middleware ini menggunakan abort().
 * Pastikan rute web sudah menggunakan middleware 'auth' terlebih dahulu.
 */
class EnsureWebRole
{
    /**
     * @param  Closure(Request): (Response)  $next
     */
    public function handle(Request $request, Closure $next, string ...$roles): Response
    {
        $user = $request->user();

        // Jika akun tidak aktif – tolak dengan 403
        if ($user && ! $user->is_active) {
            abort(403, 'Akun dinonaktifkan.');
        }

        // Jika role tidak sesuai – tolak dengan 403
        if (! empty($roles) && ! in_array($user?->role, $roles, true)) {
            abort(403, 'Akses ditolak. Anda tidak memiliki izin untuk halaman ini.');
        }

        return $next($request);
    }
}
