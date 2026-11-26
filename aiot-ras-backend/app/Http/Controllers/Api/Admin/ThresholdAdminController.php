<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Controller;
use App\Http\Requests\Threshold\SaveThresholdRequest;
use App\Http\Resources\ThresholdResource;
use App\Models\Threshold;
use App\Services\ThresholdService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class ThresholdAdminController extends Controller
{
    public function __construct(
        protected ThresholdService $thresholdService
    ) {}

    /**
     * GET /api/admin/thresholds
     */
    public function index(): AnonymousResourceCollection
    {
        $thresholds = $this->thresholdService->listThresholds();

        return ThresholdResource::collection($thresholds);
    }

    /**
     * POST /api/admin/thresholds
     * Menyimpan atau memperbarui konfigurasi ambang batas parameter.
     */
    public function store(SaveThresholdRequest $request): JsonResponse
    {
        $parameter = $request->validated('parameter');
        $threshold = $this->thresholdService->saveThreshold($parameter, $request->validated());

        return (new ThresholdResource($threshold))
            ->response()
            ->setStatusCode(200);
    }

    /**
     * GET /api/admin/thresholds/{parameter}
     */
    public function show(string $parameter): ThresholdResource
    {
        $threshold = Threshold::where('parameter', $parameter)->firstOrFail();

        return new ThresholdResource($threshold);
    }

    /**
     * PUT/PATCH /api/admin/thresholds/{parameter}
     */
    public function update(SaveThresholdRequest $request, string $parameter): ThresholdResource
    {
        $threshold = $this->thresholdService->saveThreshold($parameter, $request->validated());

        return new ThresholdResource($threshold);
    }

    /**
     * DELETE /api/admin/thresholds/{parameter}
     */
    public function destroy(string $parameter): JsonResponse
    {
        $threshold = Threshold::where('parameter', $parameter)->firstOrFail();
        $this->thresholdService->deleteThreshold($threshold);

        return response()->json([
            'message' => 'Konfigurasi ambang batas parameter berhasil dihapus.',
        ], 200);
    }
}
