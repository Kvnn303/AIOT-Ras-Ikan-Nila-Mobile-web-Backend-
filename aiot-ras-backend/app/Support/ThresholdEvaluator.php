<?php

namespace App\Support;

class ThresholdEvaluator
{
    /**
     * Mengevaluasi nilai sensor terhadap ambang batas.
     * Mengembalikan status (normal|warning|danger), arah (low|high), dan pesan peringatan bahasa Indonesia.
     *
     * @param  array<string, mixed>|object|null  $threshold
     */
    public static function evaluate(string $parameter, ?float $value, array|object|null $threshold = null): EvaluationResult
    {
        if ($value === null || $threshold === null) {
            return new EvaluationResult(
                parameter: $parameter,
                value: $value,
                level: EvaluationResult::LEVEL_NORMAL,
                direction: null,
                message: null
            );
        }

        $normalMin = is_array($threshold) ? ($threshold['normal_min'] ?? null) : ($threshold->normal_min ?? null);
        $normalMax = is_array($threshold) ? ($threshold['normal_max'] ?? null) : ($threshold->normal_max ?? null);
        $dangerMin = is_array($threshold) ? ($threshold['danger_min'] ?? null) : ($threshold->danger_min ?? null);
        $dangerMax = is_array($threshold) ? ($threshold['danger_max'] ?? null) : ($threshold->danger_max ?? null);

        $normalMin = $normalMin !== null ? (float) $normalMin : null;
        $normalMax = $normalMax !== null ? (float) $normalMax : null;
        $dangerMin = $dangerMin !== null ? (float) $dangerMin : null;
        $dangerMax = $dangerMax !== null ? (float) $dangerMax : null;

        $level = EvaluationResult::LEVEL_NORMAL;
        $direction = null;

        // 1. Prioritas evaluasi bahaya (danger)
        if ($dangerMin !== null && $value < $dangerMin) {
            $level = EvaluationResult::LEVEL_DANGER;
            $direction = EvaluationResult::DIRECTION_LOW;
        } elseif ($dangerMax !== null && $value > $dangerMax) {
            $level = EvaluationResult::LEVEL_DANGER;
            $direction = EvaluationResult::DIRECTION_HIGH;
        }
        // 2. Evaluasi peringatan (warning)
        elseif ($normalMin !== null && $value < $normalMin) {
            $level = EvaluationResult::LEVEL_WARNING;
            $direction = EvaluationResult::DIRECTION_LOW;
        } elseif ($normalMax !== null && $value > $normalMax) {
            $level = EvaluationResult::LEVEL_WARNING;
            $direction = EvaluationResult::DIRECTION_HIGH;
        }

        // 3. Susun pesan peringatan bahasa Indonesia jika tidak normal
        $message = null;
        if ($direction !== null) {
            $label = SensorParameter::label($parameter);
            $formattedValue = SensorParameter::formatValue($parameter, $value);
            $statusText = $direction === EvaluationResult::DIRECTION_LOW ? 'terlalu rendah' : 'terlalu tinggi';
            $message = "{$label} {$statusText} ({$formattedValue})";
        }

        return new EvaluationResult(
            parameter: $parameter,
            value: $value,
            level: $level,
            direction: $direction,
            message: $message
        );
    }

    /**
     * Memvalidasi konsistensi hierarki ambang batas:
     * danger_min <= normal_min <= normal_max <= danger_max (untuk yang tidak null).
     */
    public static function isConsistent(?float $normalMin, ?float $normalMax, ?float $dangerMin, ?float $dangerMax): bool
    {
        // 1. danger_min tidak boleh melebihi nilai ambang lainnya
        if ($dangerMin !== null) {
            if ($normalMin !== null && $dangerMin > $normalMin) {
                return false;
            }
            if ($normalMax !== null && $dangerMin > $normalMax) {
                return false;
            }
            if ($dangerMax !== null && $dangerMin > $dangerMax) {
                return false;
            }
        }

        // 2. normal_min tidak boleh melebihi normal_max atau danger_max
        if ($normalMin !== null) {
            if ($normalMax !== null && $normalMin > $normalMax) {
                return false;
            }
            if ($dangerMax !== null && $normalMin > $dangerMax) {
                return false;
            }
        }

        // 3. normal_max tidak boleh melebihi danger_max
        if ($normalMax !== null && $dangerMax !== null && $normalMax > $dangerMax) {
            return false;
        }

        return true;
    }
}
