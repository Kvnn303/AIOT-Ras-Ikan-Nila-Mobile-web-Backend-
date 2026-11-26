<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\AlertResource;
use App\Models\Alert;
use App\Services\AlertService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class AlertController extends Controller
{
    public function __construct(
        protected AlertService $alertService
    ) {}

    /**
     * GET /api/alerts
     */
    public function index(Request $request): AnonymousResourceCollection
    {
        $validated = $request->validate([
            'pond_id' => ['nullable', 'integer'],
            'active' => ['nullable', 'boolean'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ]);

        $pondId = isset($validated['pond_id']) ? (int) $validated['pond_id'] : null;
        $activeOnly = array_key_exists('active', $validated) ? (bool) $validated['active'] : null;
        $perPage = (int) ($validated['per_page'] ?? 15);

        $alerts = $this->alertService->listAlerts($pondId, $activeOnly, $perPage);

        return AlertResource::collection($alerts);
    }

    public function recent(): JsonResponse
    {
        return response()->json($this->alertService->recentSummary());
    }

    /**
     * PATCH /api/alerts/{alert}/read
     */
    public function markAsRead(Alert $alert): AlertResource
    {
        $updated = $this->alertService->markAsRead($alert);

        return new AlertResource($updated);
    }
}
