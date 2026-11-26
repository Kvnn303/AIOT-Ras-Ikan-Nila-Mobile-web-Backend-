<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;

class Pond extends Model
{
    use HasFactory;

    public const MODE_AUTO = 'auto';

    public const MODE_MANUAL = 'manual';

    protected $fillable = [
        'name',
        'location',
        'control_mode',
        'filtration_desired',
        'filtration_actual',
        'filtration_actual_at',
        'fill_valve_desired',
        'fill_valve_actual',
        'fill_valve_actual_at',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'filtration_desired' => 'boolean',
            'filtration_actual' => 'boolean',
            'filtration_actual_at' => 'datetime',
            'fill_valve_desired' => 'boolean',
            'fill_valve_actual' => 'boolean',
            'fill_valve_actual_at' => 'datetime',
            'is_active' => 'boolean',
        ];
    }

    public function devices(): HasMany
    {
        return $this->hasMany(Device::class);
    }

    public function readings(): HasMany
    {
        return $this->hasMany(SensorReading::class);
    }

    public function latestReading(): HasOne
    {
        return $this->hasOne(SensorReading::class)->latestOfMany('recorded_at');
    }

    public function latestActiveDevice(): HasOne
    {
        return $this->hasOne(Device::class)
            ->where('is_active', true)
            ->latestOfMany('last_seen_at');
    }

    public function alerts(): HasMany
    {
        return $this->hasMany(Alert::class);
    }

    public function activeAlerts(): HasMany
    {
        return $this->hasMany(Alert::class)->whereNull('resolved_at');
    }
}
