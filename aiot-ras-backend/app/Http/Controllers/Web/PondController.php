<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use App\Models\Pond;
use App\Models\Threshold;
use App\Services\AlertService;
use App\Services\PondMonitoringService;
use App\Services\PondService;
use App\Support\SensorParameter;
use Illuminate\View\View;

class PondController extends Controller
{
    public function __construct(
        private readonly PondService $pondService,
        private readonly PondMonitoringService $monitoringService,
        private readonly AlertService $alertService,
    ) {}

    /**
     * Daftar kolam.
     */
    public function index(): View
    {
        $ponds = $this->pondService->listPonds(onlyActive: false);

        return view('web.ponds.index', compact('ponds'));
    }

    /**
     * Detail kolam: pembacaan terkini + sparkline 24 jam semua parameter.
     */
    public function show(Pond $pond): View
    {
        $latest = $this->monitoringService->getLatestReading($pond);
        $thresholds = Threshold::all()->keyBy('parameter');
        $alerts = $this->alertService->listAlerts(pondId: $pond->id, activeOnly: true, perPage: 10);

        // Sparkline data 24 jam per parameter (hourly bucket)
        $sparklines = [];
        foreach (SensorParameter::all() as $param) {
            try {
                $sparklines[$param] = $this->monitoringService->getSeries(
                    pond: $pond,
                    parameter: $param,
                    from: now()->subHours(24)->toIso8601String(),
                    bucket: 'hour',
                );
            } catch (\Throwable) {
                $sparklines[$param] = [];
            }
        }

        return view('web.ponds.show', compact('pond', 'latest', 'thresholds', 'alerts', 'sparklines'));
    }
}
