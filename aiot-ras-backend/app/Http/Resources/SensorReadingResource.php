<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class SensorReadingResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'pond_id' => $this->pond_id,
            'device_id' => $this->device_id,
            'recorded_at' => $this->recorded_at?->toIso8601String(),
            'ph' => $this->ph,
            'temperature' => $this->temperature,
            'ammonia' => $this->ammonia,
            'turbidity' => $this->turbidity,
            'water_level' => $this->water_level,
            'dissolved_oxygen' => $this->dissolved_oxygen,
            'created_at' => $this->created_at?->toIso8601String(),
        ];
    }
}
