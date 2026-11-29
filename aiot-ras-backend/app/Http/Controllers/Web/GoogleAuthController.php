<?php

namespace App\Http\Controllers\Web;

use App\Exceptions\GoogleAuthRejected;
use App\Http\Controllers\Controller;
use App\Services\GoogleAuthService;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\Log;
use Laravel\Socialite\Facades\Socialite;
use Throwable;

class GoogleAuthController extends Controller
{
    public function __construct(private readonly GoogleAuthService $googleAuthService) {}

    public function redirect(): RedirectResponse
    {
        return Socialite::driver('google')->redirect();
    }

    public function callback(Request $request): RedirectResponse
    {
        try {
            $providerUser = Socialite::driver('google')->user();
            $raw = $providerUser->getRaw();
            $user = $this->googleAuthService->authenticateProfile([
                'sub' => $raw['sub'] ?? $providerUser->getId(),
                'email' => $providerUser->getEmail(),
                'email_verified' => ($raw['email_verified'] ?? $raw['verified_email'] ?? false) === true,
            ], 'web_google', $request->ip(), $request->userAgent());
        } catch (GoogleAuthRejected) {
            return redirect()->route('login')->withErrors([
                'email' => 'Akun Google ini tidak diizinkan masuk.',
            ]);
        } catch (Throwable $exception) {
            Log::warning('google_oauth_failed', ['exception' => $exception::class]);
            $this->googleAuthService->recordRejectedAttempt('web_google', $request->ip(), $request->userAgent());

            return redirect()->route('login')->withErrors([
                'email' => 'Akun Google ini tidak diizinkan masuk.',
            ]);
        }

        Auth::login($user);
        $request->session()->regenerate();

        return redirect()->intended(route('web.dashboard'));
    }
}
