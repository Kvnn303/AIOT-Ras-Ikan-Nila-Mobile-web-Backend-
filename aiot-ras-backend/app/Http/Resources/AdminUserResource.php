<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;

class AdminUserResource extends UserResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return array_merge(parent::toArray($request), [
            'google_linked' => $this->google_id !== null,
            'last_login_at' => $this->last_login_at?->utc()->format('Y-m-d\TH:i:s\Z'),
            'last_login_method' => $this->last_login_method,
        ]);
    }
}
