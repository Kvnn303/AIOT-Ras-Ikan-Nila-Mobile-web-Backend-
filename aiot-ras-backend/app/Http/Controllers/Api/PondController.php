<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\PondResource;
use App\Models\Pond;
use App\Services\PondService;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class PondController extends Controller
{
    public function __construct(
        protected PondService $pondService
    ) {}

    /**
     * GET /api/ponds
     */
    public function index(Request $request): AnonymousResourceCollection
    {
        $onlyActive = $request->boolean('active', false);
        $ponds = $this->pondService->listPonds($onlyActive);

        return PondResource::collection($ponds);
    }

    /**
     * GET /api/ponds/{pond}
     */
    public function show(Pond $pond): PondResource
    {
        $pond->load(['devices']);

        return new PondResource($pond);
    }
}
