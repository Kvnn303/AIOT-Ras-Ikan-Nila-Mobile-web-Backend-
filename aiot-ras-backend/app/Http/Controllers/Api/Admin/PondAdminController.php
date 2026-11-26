<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Controller;
use App\Http\Requests\Pond\StorePondRequest;
use App\Http\Requests\Pond\UpdatePondRequest;
use App\Http\Resources\PondResource;
use App\Models\Pond;
use App\Services\PondService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class PondAdminController extends Controller
{
    public function __construct(
        protected PondService $pondService
    ) {}

    /**
     * GET /api/admin/ponds
     */
    public function index(): AnonymousResourceCollection
    {
        $ponds = $this->pondService->listPonds();

        return PondResource::collection($ponds);
    }

    /**
     * POST /api/admin/ponds
     */
    public function store(StorePondRequest $request): JsonResponse
    {
        $pond = $this->pondService->createPond($request->validated());

        return (new PondResource($pond))
            ->response()
            ->setStatusCode(201);
    }

    /**
     * GET /api/admin/ponds/{pond}
     */
    public function show(Pond $pond): PondResource
    {
        $pond->load(['devices']);

        return new PondResource($pond);
    }

    /**
     * PUT/PATCH /api/admin/ponds/{pond}
     */
    public function update(UpdatePondRequest $request, Pond $pond): PondResource
    {
        $updated = $this->pondService->updatePond($pond, $request->validated());

        return new PondResource($updated);
    }

    /**
     * DELETE /api/admin/ponds/{pond}
     */
    public function destroy(Pond $pond): JsonResponse
    {
        $this->pondService->deletePond($pond);

        return response()->json([
            'message' => 'Kolam berhasil dihapus.',
        ], 200);
    }
}
