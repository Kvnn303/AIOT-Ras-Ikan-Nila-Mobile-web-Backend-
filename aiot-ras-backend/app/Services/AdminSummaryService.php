<?php

namespace App\Services;

use App\Models\Alert;
use App\Models\Device;
use App\Models\User;

class AdminSummaryService
{
    public function __construct(
        protected PondService $pondService,
    ) {}

    /**
     * @return array<string, mixed>
     */
    public function summarize(): array
    {
        $ponds = $this->pondService->listPonds();
        $pondStatuses = array_fill_keys(PondService::DISPLAY_STATUSES, 0);

        foreach ($ponds as $pond) {
            $status = $pond->computed_display_status;
            $pondStatuses[$status]++;
        }

        $devices = Device::query()->get(['id', 'is_active', 'last_seen_at']);
        $users = User::query()->get(['id', 'role', 'is_active', 'google_id']);

        return [
            'ponds' => [
                'total' => $ponds->count(),
                'active' => $ponds->where('is_active', true)->count(),
                'by_status' => $pondStatuses,
            ],
            'devices' => [
                'total' => $devices->count(),
                'active' => $devices->where('is_active', true)->count(),
                'offline' => $devices
                    ->filter(fn (Device $device): bool => ! $device->isOnline())
                    ->count(),
            ],
            'alerts' => [
                'active' => Alert::query()->active()->count(),
                'unread' => Alert::query()->whereNull('read_at')->count(),
            ],
            'users' => [
                'total' => $users->count(),
                'active' => $users->where('is_active', true)->count(),
                'admin' => $users->where('role', User::ROLE_ADMIN)->count(),
                'petugas' => $users->where('role', User::ROLE_PETUGAS)->count(),
                'google_linked' => $users->whereNotNull('google_id')->count(),
            ],
            'generated_at' => now()->utc()->format('Y-m-d\TH:i:s\Z'),
        ];
    }
}
