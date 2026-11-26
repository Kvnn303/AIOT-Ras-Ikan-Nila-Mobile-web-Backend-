<?php

namespace Database\Factories;

use App\Models\Alert;
use App\Models\Pond;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Alert>
 */
class AlertFactory extends Factory
{
    public function definition(): array
    {
        $param = $this->faker->randomElement(['ph', 'temperature', 'ammonia', 'turbidity', 'water_level', 'dissolved_oxygen']);
        $level = $this->faker->randomElement(['warning', 'danger']);
        $direction = $this->faker->randomElement(['low', 'high']);
        $value = $this->faker->randomFloat(2, 1.0, 50.0);

        return [
            'pond_id' => Pond::factory(),
            'parameter' => $param,
            'level' => $level,
            'direction' => $direction,
            'value' => $value,
            'message' => "{$param} terlalu {$direction} ({$value})",
            'triggered_at' => now(),
            'resolved_at' => null,
            'read_at' => null,
        ];
    }
}
