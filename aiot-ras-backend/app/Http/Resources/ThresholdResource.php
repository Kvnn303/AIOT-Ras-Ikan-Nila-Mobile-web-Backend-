<?php

namespace App\Http\Resources;

use App\Support\SensorParameter;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class ThresholdResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'parameter' => $this->parameter,
            'label' => SensorParameter::label($this->parameter),
            'unit' => SensorParameter::unit($this->parameter),
            'decimals' => SensorParameter::decimals($this->parameter),
            'normal_min' => $this->normal_min,
            'normal_max' => $this->normal_max,
            'danger_min' => $this->danger_min,
            'danger_max' => $this->danger_max,
            'created_at' => $this->created_at?->toIso8601String(),
            'updated_at' => $this->updated_at?->toIso8601String(),
        ];
    }
}
