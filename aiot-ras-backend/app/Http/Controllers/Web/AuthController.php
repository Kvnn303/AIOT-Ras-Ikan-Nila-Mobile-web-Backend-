<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\View\View;

class AuthController extends Controller
{
    /**
     * Tampilkan form login.
     */
    public function create(): View|RedirectResponse
    {
        if (Auth::check()) {
            return redirect()->route('web.dashboard');
        }

        return view('auth.login');
    }

    /**
     * Proses login session.
     */
    public function store(Request $request): RedirectResponse
    {
        if (! (bool) config('auth.password_login_enabled', true)) {
            return back()->withErrors(['email' => 'Login dengan email dan kata sandi dinonaktifkan.']);
        }

        $credentials = $request->validate([
            'email' => ['required', 'email'],
            'password' => ['required', 'string'],
        ]);

        // Cek akun ada dan aktif sebelum attempt
        $user = User::where('email', $credentials['email'])->first();

        if (! $user) {
            return back()->withErrors(['email' => 'Kredensial tidak valid.'])->onlyInput('email');
        }

        if (! $user->is_active) {
            return back()->withErrors(['email' => 'Akun dinonaktifkan. Hubungi administrator.'])->onlyInput('email');
        }

        if (! in_array($user->role, [User::ROLE_ADMIN, User::ROLE_PETUGAS], true)) {
            return back()->withErrors(['email' => 'Akun tidak memiliki akses ke sistem ini.'])->onlyInput('email');
        }

        if (! Auth::attempt($credentials, $request->boolean('remember'))) {
            return back()->withErrors(['email' => 'Kredensial tidak valid.'])->onlyInput('email');
        }

        $request->session()->regenerate();

        return redirect()->intended(route('web.dashboard'));
    }

    /**
     * Logout dan hapus session.
     */
    public function destroy(Request $request): RedirectResponse
    {
        Auth::logout();

        $request->session()->invalidate();
        $request->session()->regenerateToken();

        return redirect()->route('login')->with('status', 'Anda telah keluar.');
    }
}
