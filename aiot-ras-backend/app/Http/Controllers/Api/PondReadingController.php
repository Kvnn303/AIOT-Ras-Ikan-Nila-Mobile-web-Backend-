<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\SensorReadingResource;
use App\Models\Pond;
use App\Services\PondMonitoringService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class PondReadingController extends Controller
{
    public function __construct(
        protected PondMonitoringService $monitoringService
    ) {}

    /**
     * GET /api/ponds/{pond}/readings/latest
     */
    public function latest(Pond $pond): JsonResponse
    {
        $latest = $this->monitoringService->getLatestReading($pond);

        return response()->json($latest, 200);
    }

    /**
     * GET /api/ponds/{pond}/readings
     */
    public function index(Request $request, Pond $pond): AnonymousResourceCollection
    {
        $validated = $request->validate([
            'from' => ['nullable', 'date'],
            'to' => ['nullable', 'date'],
            'parameter' => ['nullable', 'string', 'in:ph,temperature,ammonia,turbidity,water_level,dissolved_oxygen'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ]);

        $perPage = (int) ($validated['per_page'] ?? 15);
        $readings = $this->monitoringService->getReadings(
            $pond,
            $validated['from'] ?? null,
            $validated['to'] ?? null,
            $validated['parameter'] ?? null,
            $perPage
        );

        return SensorReadingResource::collection($readings);
    }

    /**
     * GET /api/ponds/{pond}/readings/series
     */
    public function series(Request $request, Pond $pond): JsonResponse
    {
        $request->validate([
            'parameter' => ['required', 'string'],
            'from' => ['nullable', 'date'],
            'to' => ['nullable', 'date'],
            'bucket' => ['nullable', 'string', 'in:hour,day'],
        ]);

        $series = $this->monitoringService->getSeries(
            $pond,
            $request->query('parameter'),
            $request->query('from'),
            $request->query('to'),
            $request->query('bucket', 'hour')
        );

        return response()->json([
            'pond_id' => $pond->id,
            'parameter' => $request->query('parameter'),
            'bucket' => $request->query('bucket', 'hour'),
            'data' => $series,
        ], 200);
    }

    /**
     * GET /api/ponds/{pond}/summary
     */
    public function summary(Pond $pond): JsonResponse
    {
        $summary = $this->monitoringService->getSummary($pond);

        return response()->json($summary, 200);
    }
}
