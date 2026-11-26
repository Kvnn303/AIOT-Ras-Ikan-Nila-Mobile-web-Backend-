<?php

namespace App\Support;

final readonly class EvaluationResult
{
    public const LEVEL_NORMAL = 'normal';

    public const LEVEL_WARNING = 'warning';

    public const LEVEL_DANGER = 'danger';

    public const DIRECTION_LOW = 'low';

    public const DIRECTION_HIGH = 'high';

    public function __construct(
        public string $parameter,
        public ?float $value,
        public string $level,
        public ?string $direction,
        public ?string $message = null
    ) {}

    public function isNormal(): bool
    {
        return $this->level === self::LEVEL_NORMAL;
    }

    public function isWarning(): bool
    {
        return $this->level === self::LEVEL_WARNING;
    }

    public function isDanger(): bool
    {
        return $this->level === self::LEVEL_DANGER;
    }

    public function hasAlert(): bool
    {
        return ! $this->isNormal();
    }

    public function toArray(): array
    {
        return [
            'parameter' => $this->parameter,
            'value' => $this->value,
            'level' => $this->level,
            'direction' => $this->direction,
            'message' => $this->message,
        ];
    }
}
