<?php

namespace App\Services;

use App\Contracts\GoogleIdTokenVerifier;
use App\Exceptions\GoogleAuthRejected;
use App\Models\AuthEvent;
use App\Models\User;
use Illuminate\Support\Carbon;
use Throwable;

class GoogleAuthService
{
    public function __construct(private readonly GoogleIdTokenVerifier $verifier) {}

    public function authenticateIdToken(string $idToken, ?string $ip = null, ?string $userAgent = null): User
    {
        try {
            $claims = $this->verifier->verify($idToken);
        } catch (Throwable) {
            $claims = null;
        }

        if (! is_array($claims) || ! $this->claimsAreAllowed($claims)) {
            $email = is_array($claims) && is_string($claims['email'] ?? null) ? $claims['email'] : null;
            $this->record(null, $email, 'api_google', 'denied', $ip, $userAgent);
            throw new GoogleAuthRejected;
        }

        return $this->authenticateProfile([
            'sub' => $claims['sub'] ?? null,
            'email' => $claims['email'] ?? null,
            'email_verified' => $claims['email_verified'] ?? false,
        ], 'api_google', $ip, $userAgent);
    }

    public function recordRejectedAttempt(string $method, ?string $ip = null, ?string $userAgent = null): void
    {
        $this->record(null, null, $method, 'denied', $ip, $userAgent);
    }

    /** @param array<string, mixed> $profile */
    public function authenticateProfile(array $profile, string $method = 'web_google', ?string $ip = null, ?string $userAgent = null): User
    {
        $sub = $profile['sub'] ?? null;
        $email = $profile['email'] ?? null;

        if (! is_string($sub) || $sub === '' || ! is_string($email) || $email === '' || ($profile['email_verified'] ?? false) !== true) {
            $this->record(null, is_string($email) ? $email : null, $method, 'denied', $ip, $userAgent);
            throw new GoogleAuthRejected;
        }

        $user = User::query()->where('google_id', $sub)->first()
            ?? User::query()->whereRaw('LOWER(email) = ?', [mb_strtolower($email)])->first();

        if (! $user || ! $user->is_active || ($user->google_id !== null && ! hash_equals((string) $user->google_id, $sub))) {
            $this->record($user?->id, $email, $method, 'denied', $ip, $userAgent);
            throw new GoogleAuthRejected;
        }

        if ($user->google_id === null) {
            $user->google_id = $sub;
        }
        $user->last_login_at = now();
        $user->last_login_method = 'google';
        $user->save();

        $this->record($user->id, $email, $method, 'success', $ip, $userAgent);

        return $user;
    }

    /** @param array<string, mixed> $claims */
    private function claimsAreAllowed(array $claims): bool
    {
        $issuer = $claims['iss'] ?? null;
        $expiration = $claims['exp'] ?? null;
        $audience = $claims['aud'] ?? null;
        $email = $claims['email'] ?? null;
        $emailVerified = $claims['email_verified'] ?? false;
        $allowedAudiences = config('services.google.allowed_audiences', []);

        if (is_string($allowedAudiences)) {
            $allowedAudiences = explode(',', $allowedAudiences);
        }
        $allowedAudiences = array_values(array_filter(array_map(
            static fn ($value): string => trim((string) $value),
            is_array($allowedAudiences) ? $allowedAudiences : []
        )));
        $tokenAudiences = is_array($audience) ? $audience : [$audience];
        $audienceAllowed = count(array_intersect($allowedAudiences, array_filter($tokenAudiences, 'is_string'))) > 0;

        return in_array($issuer, ['accounts.google.com', 'https://accounts.google.com'], true)
            && (is_int($expiration) || (is_string($expiration) && ctype_digit($expiration)))
            && (int) $expiration > Carbon::now()->timestamp
            && $audienceAllowed
            && $emailVerified === true
            && is_string($email)
            && trim($email) !== '';
    }

    private function record(?int $userId, ?string $email, string $method, string $outcome, ?string $ip, ?string $userAgent): void
    {
        AuthEvent::query()->create([
            'user_id' => $userId,
            'email_hash' => $email ? hash('sha256', mb_strtolower($email)) : null,
            'method' => $method,
            'outcome' => $outcome,
            'ip' => $ip,
            'user_agent' => $userAgent ? mb_substr($userAgent, 0, 1000) : null,
            'created_at' => now(),
        ]);
    }
}
