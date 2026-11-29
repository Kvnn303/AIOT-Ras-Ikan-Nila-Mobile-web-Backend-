<?php

namespace App\Contracts;

interface GoogleIdTokenVerifier
{
    /** @return array<string, mixed>|null */
    public function verify(string $idToken): ?array;
}
