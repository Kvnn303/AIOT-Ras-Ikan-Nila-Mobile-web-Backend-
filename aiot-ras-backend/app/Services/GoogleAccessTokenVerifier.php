<?php

namespace App\Services;

use App\Contracts\GoogleIdTokenVerifier;
use Firebase\JWT\JWK;
use Firebase\JWT\JWT;
use Google\Auth\AccessToken;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use phpseclib3\Crypt\RSA;
use Throwable;

class GoogleAccessTokenVerifier implements GoogleIdTokenVerifier
{
    public function __construct(private readonly ?string $certsLocation = null) {}

    public function verify(string $idToken): ?array
    {
        try {
            // AccessToken::verify() in google/auth v1.55 requires phpseclib v3
            // for RS256. Some supported installs provide phpseclib v4 instead.
            if (class_exists(RSA::class)) {
                $options = ['throwException' => true];
                if ($this->certsLocation !== null) {
                    $options['certsLocation'] = $this->certsLocation;
                }

                $claims = (new AccessToken)->verify($idToken, $options);

                return is_array($claims) ? $claims : null;
            }

            $jwks = $this->loadJwks();
            $keys = JWK::parseKeySet($jwks, 'RS256');
            $claims = JWT::decode($idToken, $keys);

            return (array) $claims;
        } catch (Throwable) {
            return null;
        }
    }

    /** @return array<string, mixed> */
    private function loadJwks(): array
    {
        $location = $this->certsLocation ?? AccessToken::FEDERATED_SIGNON_CERT_URL;

        if (! str_starts_with($location, 'http')) {
            $contents = file_get_contents($location);
            $jwks = is_string($contents) ? json_decode($contents, true) : null;

            return is_array($jwks) ? $jwks : [];
        }

        return Cache::remember('google_federated_signon_jwks', now()->addHour(), function () use ($location): array {
            $response = Http::acceptJson()->timeout(5)->get($location)->throw();
            $jwks = $response->json();

            return is_array($jwks) ? $jwks : [];
        });
    }
}
