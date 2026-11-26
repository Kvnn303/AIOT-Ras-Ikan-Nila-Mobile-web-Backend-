<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Device\StoreReadingRequest;
use App\Models\Device;
use App\Services\ReadingProcessor;
use Illuminate\Http\JsonResponse;

class DeviceReadingController extends Controller
{
    public function __construct(
        protected ReadingProcessor $readingProcessor
    ) {}

    /**
     * POST /api/device/readings
     */
    public function store(StoreReadingRequest $request): JsonResponse
    {
        /** @var Device $device */
        $device = $request->attributes->get('device');

        $result = $this->readingProcessor->process($device, $request->validated());

        return response()->json($result, 201);
    }
}
