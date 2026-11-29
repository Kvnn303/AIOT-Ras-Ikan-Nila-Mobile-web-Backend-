<?php

namespace Tests\Unit;

use App\Services\GoogleAccessTokenVerifier;
use PHPUnit\Framework\TestCase;

class GoogleAccessTokenVerifierTest extends TestCase
{
    public function test_local_rsa_jwk_verifies_signature_issuer_and_expiration_without_network(): void
    {
        $key = openssl_pkey_new(['private_key_bits' => 2048, 'private_key_type' => OPENSSL_KEYTYPE_RSA]);
        $details = openssl_pkey_get_details($key);
        $path = tempnam(sys_get_temp_dir(), 'google-jwk-');
        file_put_contents($path, json_encode(['keys' => [[
            'kty' => 'RSA',
            'kid' => 'local-test-key',
            'alg' => 'RS256',
            'use' => 'sig',
            'n' => $this->base64Url($details['rsa']['n']),
            'e' => $this->base64Url($details['rsa']['e']),
        ]]], JSON_THROW_ON_ERROR));

        try {
            $token = $this->signedToken($key, ['iss' => 'https://accounts.google.com', 'exp' => time() + 300]);
            $claims = (new GoogleAccessTokenVerifier($path))->verify($token);

            $this->assertSame('https://accounts.google.com', $claims['iss'] ?? null);
            $this->assertSame('local-test-key', $claims['sub'] ?? null);
            $this->assertNull((new GoogleAccessTokenVerifier($path))->verify(
                $this->signedToken($key, ['iss' => 'https://accounts.google.com', 'exp' => time() - 1])
            ));
            $this->assertNull((new GoogleAccessTokenVerifier($path))->verify($token.'.tampered'));
        } finally {
            unlink($path);
        }
    }

    private function signedToken($key, array $overrides): string
    {
        $header = ['alg' => 'RS256', 'kid' => 'local-test-key', 'typ' => 'JWT'];
        $payload = array_replace([
            'iss' => 'accounts.google.com',
            'sub' => 'local-test-key',
            'aud' => 'audience-test',
            'iat' => time(),
            'exp' => time() + 300,
        ], $overrides);
        $input = $this->base64Url(json_encode($header, JSON_THROW_ON_ERROR)).'.'.$this->base64Url(json_encode($payload, JSON_THROW_ON_ERROR));
        openssl_sign($input, $signature, $key, OPENSSL_ALGO_SHA256);

        return $input.'.'.$this->base64Url($signature);
    }

    private function base64Url(string $value): string
    {
        return rtrim(strtr(base64_encode($value), '+/', '-_'), '=');
    }
}
