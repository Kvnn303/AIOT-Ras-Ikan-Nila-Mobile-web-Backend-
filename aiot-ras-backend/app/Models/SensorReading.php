<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class SensorReading extends Model
{
    use HasFactory;

    protected $fillable = [
        'pond_id',
        'device_id',
        'recorded_at',
        'ph',
        'temperature',
        'ammonia',
        'turbidity',
        'water_level',
        'dissolved_oxygen',
    ];

    protected function casts(): array
    {
        return [
            'recorded_at' => 'datetime',
            'ph' => 'float',
            'temperature' => 'float',
            'ammonia' => 'float',
            'turbidity' => 'float',
            'water_level' => 'float',
            'dissolved_oxygen' => 'float',
        ];
    }

    public function pond(): BelongsTo
    {
        return $this->belongsTo(Pond::class);
    }

    public function device(): BelongsTo
    {
        return $this->belongsTo(Device::class);
    }
}
