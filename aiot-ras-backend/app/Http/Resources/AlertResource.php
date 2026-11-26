<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class AlertResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'pond_id' => $this->pond_id,
            'parameter' => $this->parameter,
            'level' => $this->level,
            'direction' => $this->direction,
            'value' => $this->value,
            'message' => $this->message,
            'triggered_at' => $this->triggered_at?->toIso8601String(),
            'resolved_at' => $this->resolved_at?->toIso8601String(),
            'read_at' => $this->read_at?->toIso8601String(),
            'is_active' => $this->resolved_at === null,
            'created_at' => $this->created_at?->toIso8601String(),
            'updated_at' => $this->updated_at?->toIso8601String(),
        ];
    }
}
