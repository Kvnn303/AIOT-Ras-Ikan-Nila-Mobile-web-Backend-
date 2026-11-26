<?php

namespace App\Services;

use App\Models\Alert;
use App\Support\TimeDisplay;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;

class AlertService
{
    /**
     * Ringkasan peringatan belum dibaca untuk lonceng, lencana, dan toast.
     */
    public function recentSummary(): array
    {
        $unread = Alert::with('pond')
            ->whereNull('read_at')
            ->whereNull('resolved_at')
            ->latest('triggered_at');

        $unreadCount = (clone $unread)->count();
        $worstLevel = (clone $unread)->where('level', Alert::LEVEL_DANGER)->exists()
            ? Alert::LEVEL_DANGER
            : ((clone $unread)->exists() ? Alert::LEVEL_WARNING : null);

        $alerts = $unread->limit(5)->get()->map(fn (Alert $alert): array => [
            'id' => $alert->id,
            'pond_id' => $alert->pond_id,
            'pond_name' => $alert->pond?->name ?? 'Kolam',
            'level' => $alert->level,
            'message' => $alert->message,
            'triggered_at' => $alert->triggered_at?->toIso8601String(),
            'time' => TimeDisplay::wib($alert->triggered_at),
            'relative' => TimeDisplay::relative($alert->triggered_at),
        ])->all();

        return [
            'unread_count' => $unreadCount,
            'worst_level' => $worstLevel,
            'alerts' => $alerts,
        ];
    }

    /**
     * Mengambil daftar peringatan dengan filter kolam dan status aktif.
     */
    public function listAlerts(?int $pondId = null, ?bool $activeOnly = null, int $perPage = 15): LengthAwarePaginator
    {
        $query = Alert::with('pond');

        if ($pondId !== null) {
            $query->where('pond_id', $pondId);
        }

        if ($activeOnly === true) {
            $query->whereNull('resolved_at');
        } elseif ($activeOnly === false) {
            $query->whereNotNull('resolved_at');
        }

        return $query->latest('triggered_at')->paginate($perPage);
    }

    /**
     * Menandai peringatan telah dibaca oleh pengguna.
     */
    public function markAsRead(Alert $alert): Alert
    {
        if ($alert->read_at === null) {
            $alert->update([
                'read_at' => now(),
            ]);
        }

        return $alert->fresh();
    }
}
