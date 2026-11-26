<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use App\Models\Alert;
use App\Services\AlertService;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\View\View;

class AlertController extends Controller
{
    public function __construct(private readonly AlertService $alertService) {}

    public function index(Request $request): View
    {
        $filter = $request->input('filter', 'all');
        $pondId = $request->input('pond_id');

        $activeOnly = match ($filter) {
            'active' => true,
            'resolved' => false,
            default => null,
        };

        // Filter "unread" – belum dibaca, aktif saja
        if ($filter === 'unread') {
            $alerts = Alert::with('pond')
                ->whereNull('read_at')
                ->whereNull('resolved_at')
                ->when($pondId, fn ($q) => $q->where('pond_id', $pondId))
                ->latest('triggered_at')
                ->paginate(20)
                ->withQueryString();
        } else {
            $alerts = $this->alertService->listAlerts(
                pondId: $pondId ? (int) $pondId : null,
                activeOnly: $activeOnly,
                perPage: 20,
            );
        }

        return view('web.alerts.index', compact('alerts', 'filter'));
    }

    public function markAsRead(Alert $alert): RedirectResponse
    {
        $this->alertService->markAsRead($alert);

        return back()->with('success', 'Peringatan ditandai telah dibaca.');
    }
}
