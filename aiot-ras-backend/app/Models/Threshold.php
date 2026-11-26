<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Threshold extends Model
{
    use HasFactory;

    protected $fillable = [
        'parameter',
        'normal_min',
        'normal_max',
        'danger_min',
        'danger_max',
    ];

    protected function casts(): array
    {
        return [
            'normal_min' => 'float',
            'normal_max' => 'float',
            'danger_min' => 'float',
            'danger_max' => 'float',
        ];
    }
}
