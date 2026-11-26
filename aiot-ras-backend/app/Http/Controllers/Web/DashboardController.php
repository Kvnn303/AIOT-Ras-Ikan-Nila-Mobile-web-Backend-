<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use App\Services\PondService;
use Illuminate\View\View;

class DashboardController extends Controller
{
    public function __construct(private readonly PondService $pondService) {}

    public function index(): View
    {
        $ponds = $this->pondService->listPonds(onlyActive: false);

        // Ringkasan status akhir per kolam (DESIGN.md 5.1 & 6.5a).
        // Lima hitungan ini selalu berjumlah total kolam.
        $summary = [
            'total' => $ponds->count(),
            'normal' => $ponds->filter(fn ($p) => $p->computed_display_status === 'normal')->count(),
            'warning' => $ponds->filter(fn ($p) => $p->computed_display_status === 'warning')->count(),
            'danger' => $ponds->filter(fn ($p) => $p->computed_display_status === 'danger')->count(),
            'offline' => $ponds->filter(fn ($p) => $p->computed_display_status === 'offline')->count(),
            'no_data' => $ponds->filter(fn ($p) => $p->computed_display_status === 'no_data')->count(),
        ];

        return view('web.dashboard.index', compact('ponds', 'summary'));
    }
}
