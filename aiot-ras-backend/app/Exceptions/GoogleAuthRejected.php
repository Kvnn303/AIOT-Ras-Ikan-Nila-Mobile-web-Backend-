<?php

namespace App\Exceptions;

use RuntimeException;

class GoogleAuthRejected extends RuntimeException
{
    public function __construct()
    {
        parent::__construct('Akun Google ini tidak diizinkan masuk.');
    }
}
