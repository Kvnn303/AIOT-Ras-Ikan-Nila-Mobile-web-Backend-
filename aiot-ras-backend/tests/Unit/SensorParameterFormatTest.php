<?php

namespace Tests\Unit;

use App\Support\SensorParameter;
use PHPUnit\Framework\TestCase;

class SensorParameterFormatTest extends TestCase
{
    public function test_decimals_follow_backend_rule_per_parameter(): void
    {
        $this->assertSame(2, SensorParameter::decimals(SensorParameter::PH));
        $this->assertSame(2, SensorParameter::decimals(SensorParameter::TEMPERATURE));
        $this->assertSame(3, SensorParameter::decimals(SensorParameter::AMMONIA));
        $this->assertSame(2, SensorParameter::decimals(SensorParameter::TURBIDITY));
        $this->assertSame(2, SensorParameter::decimals(SensorParameter::DISSOLVED_OXYGEN));
        $this->assertSame(2, SensorParameter::decimals(SensorParameter::WATER_LEVEL));
    }

    public function test_format_display_uses_comma_and_trims_trailing_zeros(): void
    {
        $this->assertSame('7,2', SensorParameter::formatDisplay(SensorParameter::PH, 7.2));
        $this->assertSame('7,23', SensorParameter::formatDisplay(SensorParameter::PH, 7.231));
        $this->assertSame('8', SensorParameter::formatDisplay(SensorParameter::PH, 8.0));
        $this->assertSame('0,025', SensorParameter::formatDisplay(SensorParameter::AMMONIA, 0.025));
        $this->assertSame('0,025', SensorParameter::formatDisplay(SensorParameter::AMMONIA, 0.0254));
    }
}
