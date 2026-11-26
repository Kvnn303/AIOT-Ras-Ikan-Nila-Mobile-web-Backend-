<?php

namespace Tests\Unit;

use App\Support\EvaluationResult;
use App\Support\SensorParameter;
use App\Support\ThresholdEvaluator;
use PHPUnit\Framework\TestCase;

class ThresholdEvaluatorTest extends TestCase
{
    public function test_evaluate_returns_normal_when_value_within_boundaries(): void
    {
        $threshold = [
            'normal_min' => 6.5,
            'normal_max' => 8.5,
            'danger_min' => 6.0,
            'danger_max' => 9.0,
        ];

        $result = ThresholdEvaluator::evaluate(SensorParameter::PH, 7.2, $threshold);

        $this->assertEquals(EvaluationResult::LEVEL_NORMAL, $result->level);
        $this->assertNull($result->direction);
        $this->assertNull($result->message);
        $this->assertTrue($result->isNormal());
    }

    public function test_evaluate_returns_warning_low_when_below_normal_min(): void
    {
        $threshold = [
            'normal_min' => 6.5,
            'normal_max' => 8.5,
            'danger_min' => 6.0,
            'danger_max' => 9.0,
        ];

        $result = ThresholdEvaluator::evaluate(SensorParameter::PH, 6.3, $threshold);

        $this->assertEquals(EvaluationResult::LEVEL_WARNING, $result->level);
        $this->assertEquals(EvaluationResult::DIRECTION_LOW, $result->direction);
        $this->assertEquals('pH terlalu rendah (6.30)', $result->message);
        $this->assertTrue($result->isWarning());
    }

    public function test_evaluate_returns_danger_low_when_below_danger_min(): void
    {
        $threshold = [
            'normal_min' => 6.5,
            'normal_max' => 8.5,
            'danger_min' => 6.0,
            'danger_max' => 9.0,
        ];

        $result = ThresholdEvaluator::evaluate(SensorParameter::PH, 5.8, $threshold);

        $this->assertEquals(EvaluationResult::LEVEL_DANGER, $result->level);
        $this->assertEquals(EvaluationResult::DIRECTION_LOW, $result->direction);
        $this->assertEquals('pH terlalu rendah (5.80)', $result->message);
        $this->assertTrue($result->isDanger());
    }

    public function test_evaluate_returns_warning_high_when_above_normal_max(): void
    {
        $threshold = [
            'normal_min' => null,
            'normal_max' => 0.05,
            'danger_min' => null,
            'danger_max' => 0.20,
        ];

        $result = ThresholdEvaluator::evaluate(SensorParameter::AMMONIA, 0.12, $threshold);

        $this->assertEquals(EvaluationResult::LEVEL_WARNING, $result->level);
        $this->assertEquals(EvaluationResult::DIRECTION_HIGH, $result->direction);
        $this->assertEquals('Amonia terlalu tinggi (0.120)', $result->message);
    }

    public function test_evaluate_returns_danger_high_when_above_danger_max(): void
    {
        $threshold = [
            'normal_min' => 25.0,
            'normal_max' => 32.0,
            'danger_min' => 22.0,
            'danger_max' => 35.0,
        ];

        $result = ThresholdEvaluator::evaluate(SensorParameter::TEMPERATURE, 36.2, $threshold);

        $this->assertEquals(EvaluationResult::LEVEL_DANGER, $result->level);
        $this->assertEquals(EvaluationResult::DIRECTION_HIGH, $result->direction);
        $this->assertEquals('Suhu terlalu tinggi (36.20)', $result->message);
    }

    public function test_evaluate_returns_normal_when_value_or_threshold_is_null(): void
    {
        $result1 = ThresholdEvaluator::evaluate(SensorParameter::PH, null, ['normal_min' => 6.5]);
        $this->assertTrue($result1->isNormal());

        $result2 = ThresholdEvaluator::evaluate(SensorParameter::PH, 7.5, null);
        $this->assertTrue($result2->isNormal());
    }

    public function test_is_consistent_validates_correct_hierarchy(): void
    {
        // danger_min (6.0) <= normal_min (6.5) <= normal_max (8.5) <= danger_max (9.0)
        $this->assertTrue(ThresholdEvaluator::isConsistent(6.5, 8.5, 6.0, 9.0));

        // Ambang batas hanya batas atas (contoh: Amonia)
        $this->assertTrue(ThresholdEvaluator::isConsistent(null, 0.05, null, 0.20));

        // Ambang batas hanya batas bawah (contoh: Level air)
        $this->assertTrue(ThresholdEvaluator::isConsistent(70.0, null, 50.0, null));
    }

    public function test_is_consistent_rejects_inverted_values(): void
    {
        // danger_min > normal_min -> salah
        $this->assertFalse(ThresholdEvaluator::isConsistent(6.0, 8.5, 6.5, 9.0));

        // normal_min > normal_max -> salah
        $this->assertFalse(ThresholdEvaluator::isConsistent(8.5, 6.5, 6.0, 9.0));

        // normal_max > danger_max -> salah
        $this->assertFalse(ThresholdEvaluator::isConsistent(6.5, 9.5, 6.0, 9.0));

        // danger_min > danger_max -> salah
        $this->assertFalse(ThresholdEvaluator::isConsistent(null, null, 10.0, 5.0));
    }
}
