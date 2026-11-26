<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Alert extends Model
{
    use HasFactory;

    public const LEVEL_WARNING = 'warning';

    public const LEVEL_DANGER = 'danger';

    public const DIRECTION_LOW = 'low';

    public const DIRECTION_HIGH = 'high';

    protected $fillable = [
        'pond_id',
        'parameter',
        'level',
        'direction',
        'value',
        'message',
        'triggered_at',
        'resolved_at',
        'read_at',
    ];

    protected function casts(): array
    {
        return [
            'value' => 'float',
            'triggered_at' => 'datetime',
            'resolved_at' => 'datetime',
            'read_at' => 'datetime',
        ];
    }

    public function pond(): BelongsTo
    {
        return $this->belongsTo(Pond::class);
    }

    public function scopeActive(Builder $query): Builder
    {
        return $query->whereNull('resolved_at');
    }

    public function scopeResolved(Builder $query): Builder
    {
        return $query->whereNotNull('resolved_at');
    }

    public function isActive(): bool
    {
        return $this->resolved_at === null;
    }
}
