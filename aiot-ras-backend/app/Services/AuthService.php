<?php

namespace App\Services;

use App\Models\User;
use Illuminate\Support\Facades\Hash;

class AuthService
{
    /**
     * Memproses autentikasi login pengguna.
     *
     * @return array{status: int, message?: string, token?: string, user?: User}
     */
    public function login(string $email, string $password): array
    {
        if (! (bool) config('auth.password_login_enabled', true)) {
            return [
                'status' => 403,
                'message' => 'Login dengan email dan kata sandi dinonaktifkan.',
            ];
        }

        $user = User::where('email', $email)->first();

        // 1. Kredensial tidak cocok atau pengguna tidak ditemukan -> 401
        if (! $user || ! Hash::check($password, $user->password)) {
            return [
                'status' => 401,
                'message' => 'Kredensial tidak valid.',
            ];
        }

        // 2. Akun nonaktif -> 403
        if (! $user->is_active) {
            return [
                'status' => 403,
                'message' => 'Akun dinonaktifkan.',
            ];
        }

        $user->last_login_at = now();
        $user->last_login_method = 'password';
        $user->save();

        // 3. Autentikasi sukses -> buat Sanctum token
        $token = $user->createToken('auth_token')->plainTextToken;

        return [
            'status' => 200,
            'token' => $token,
            'user' => $user,
        ];
    }

    /**
     * Mencabut token akses Sanctum yang sedang aktif.
     */
    public function logout(User $user): void
    {
        $user->currentAccessToken()?->delete();
    }
}
