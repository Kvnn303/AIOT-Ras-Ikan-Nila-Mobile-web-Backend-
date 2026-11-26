<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use App\Models\Pond;
use App\Services\PondMonitoringService;
use App\Support\SensorParameter;
use Carbon\Carbon;
use Illuminate\Http\Request;
use Illuminate\View\View;

class HistoryController extends Controller
{
    public function __construct(private readonly PondMonitoringService $monitoringService) {}

    public function index(Request $request): View
    {
        $ponds = Pond::orderBy('name')->get();
        $pondId = $request->input('pond_id');
        $parameter = $request->input('parameter', 'ph');
        $from = $request->input('from');
        $to = $request->input('to');

        $pond = $pondId ? Pond::find($pondId) : null;
        $readings = null;
        $seriesData = [];

        if ($pond && in_array($parameter, SensorParameter::all(), true)) {
            $readings = $this->monitoringService->getReadings(
                pond: $pond,
                from: $from ?: null,
                to: $to ?: null,
                parameter: $parameter,
                perPage: 20,
            );

            try {
                $bucket = ($from && $to && now()->diffInDays(Carbon::parse($to), Carbon::parse($from)) > 7) ? 'day' : 'hour';
                $seriesData = $this->monitoringService->getSeries(
                    pond: $pond,
                    parameter: $parameter,
                    from: $from ?: null,
                    to: $to ?: null,
                    bucket: $bucket,
                );
            } catch (\Throwable) {
                $seriesData = [];
            }
        }

        return view('web.history.index', compact(
            'ponds', 'pond', 'readings', 'seriesData',
            'parameter', 'from', 'to'
        ));
    }
}
