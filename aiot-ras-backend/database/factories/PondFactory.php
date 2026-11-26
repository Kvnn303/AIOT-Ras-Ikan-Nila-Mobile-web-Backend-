<?php

namespace Database\Factories;

use App\Models\Pond;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Pond>
 */
class PondFactory extends Factory
{
    public function definition(): array
    {
        return [
            'name' => 'Kolam '.$this->faker->unique()->word(),
            'location' => $this->faker->city(),
            'control_mode' => 'auto',
            'is_active' => true,
        ];
    }
}
