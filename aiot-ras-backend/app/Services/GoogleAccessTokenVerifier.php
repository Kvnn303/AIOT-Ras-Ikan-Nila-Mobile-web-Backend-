<?php

namespace App\Services;

use App\Contracts\GoogleIdTokenVerifier;
use Firebase\JWT\JWK;
use Firebase\JWT\JWT;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Throwable;
use UnexpectedValueException;

class GoogleAccessTokenVerifier implements GoogleIdTokenVerifier
{
    private const JWKS_URL = 'https://www.googleapis.com/oauth2/v3/certs';

    private const CACHE_KEY = 'google_federated_signon_jwks';

    public function __construct(private readonly ?string $certsLocation = null) {}

    public function verify(string $idToken): ?array
    {
        try {
            try {
                return $this->decodeWithJwks($idToken, $this->loadJwks());
            } catch (UnexpectedValueException $exception) {
                if (! str_contains($exception->getMessage(), '"kid" invalid')) {
                    throw $exception;
                }

                if ($this->isRemoteLocation()) {
                    Cache::forget(self::CACHE_KEY);
                }

                return $this->decodeWithJwks($idToken, $this->loadJwks());
            }
        } catch (Throwable) {
            return null;
        }
    }

    /**
     * @param  array<string, mixed>  $jwks
     * @return array<string, mixed>
     */
    private function decodeWithJwks(string $idToken, array $jwks): array
    {
        $keys = array_values(array_filter($jwks['keys'] ?? [], static function ($key): bool {
            return is_array($key)
                && ($key['kty'] ?? null) === 'RSA'
                && (! isset($key['alg']) || $key['alg'] === 'RS256')
                && (! isset($key['use']) || $key['use'] === 'sig');
        }));

        foreach ($keys as &$key) {
            $key['alg'] = 'RS256';
        }
        unset($key);

        $parsedKeys = JWK::parseKeySet(['keys' => $keys], 'RS256');

        return (array) JWT::decode($idToken, $parsedKeys);
    }

    /** @return array<string, mixed> */
    private function loadJwks(): array
    {
        $location = $this->certsLocation ?? self::JWKS_URL;

        if (! str_starts_with($location, 'http')) {
            $contents = file_get_contents($location);
            $jwks = is_string($contents) ? json_decode($contents, true) : null;

            return is_array($jwks) ? $jwks : [];
        }

        return Cache::remember(self::CACHE_KEY, now()->addHour(), function () use ($location): array {
            $response = Http::acceptJson()->timeout(5)->get($location)->throw();
            $jwks = $response->json();

            return is_array($jwks) ? $jwks : [];
        });
    }

    private function isRemoteLocation(): bool
    {
        return str_starts_with($this->certsLocation ?? self::JWKS_URL, 'http');
    }
}
