<?php

namespace Tests\Support;

use App\Contracts\GoogleIdTokenVerifier;

class FakeGoogleIdTokenVerifier implements GoogleIdTokenVerifier
{
    public ?array $claims = null;

    public function verify(string $idToken): ?array
    {
        return $this->claims;
    }
}
