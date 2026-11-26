<?php

namespace Database\Factories;

use App\Models\Pond;
use App\Models\SensorReading;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<SensorReading>
 */
class SensorReadingFactory extends Factory
{
    public function definition(): array
    {
        return [
            'pond_id' => Pond::factory(),
            'device_id' => null,
            'recorded_at' => now(),
            'ph' => $this->faker->randomFloat(2, 6.0, 9.0),
            'temperature' => $this->faker->randomFloat(2, 25.0, 32.0),
            'ammonia' => $this->faker->randomFloat(3, 0.0, 0.5),
            'turbidity' => $this->faker->randomFloat(2, 1.0, 50.0),
            'water_level' => $this->faker->randomFloat(2, 60.0, 100.0),
            'dissolved_oxygen' => $this->faker->randomFloat(2, 4.0, 10.0),
        ];
    }
}
