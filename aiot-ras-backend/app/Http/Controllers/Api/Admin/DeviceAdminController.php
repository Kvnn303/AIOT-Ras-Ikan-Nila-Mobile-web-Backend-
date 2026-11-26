<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Controller;
use App\Http\Requests\Device\StoreDeviceRequest;
use App\Http\Requests\Device\UpdateDeviceRequest;
use App\Http\Resources\DeviceResource;
use App\Models\Device;
use App\Services\DeviceService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class DeviceAdminController extends Controller
{
    public function __construct(
        protected DeviceService $deviceService
    ) {}

    /**
     * GET /api/admin/devices
     */
    public function index(Request $request): AnonymousResourceCollection
    {
        $pondId = $request->filled('pond_id') ? (int) $request->query('pond_id') : null;
        $devices = $this->deviceService->listDevices($pondId);

        return DeviceResource::collection($devices);
    }

    /**
     * POST /api/admin/devices
     */
    public function store(StoreDeviceRequest $request): JsonResponse
    {
        $result = $this->deviceService->createDevice($request->validated());
        $device = $result['device'];
        $device->plain_api_key = $result['plain_api_key'];

        return (new DeviceResource($device))
            ->response()
            ->setStatusCode(201);
    }

    /**
     * GET /api/admin/devices/{device}
     */
    public function show(Device $device): DeviceResource
    {
        $device->load('pond');

        return new DeviceResource($device);
    }

    /**
     * PUT/PATCH /api/admin/devices/{device}
     */
    public function update(UpdateDeviceRequest $request, Device $device): DeviceResource
    {
        $updated = $this->deviceService->updateDevice($device, $request->validated());

        return new DeviceResource($updated);
    }

    /**
     * POST /api/admin/devices/{device}/rotate-key
     */
    public function rotateKey(Device $device): JsonResponse
    {
        $newPlainKey = $this->deviceService->rotateKey($device);

        return response()->json([
            'message' => 'Kunci perangkat berhasil diputar ulang.',
            'device_id' => $device->id,
            'plain_api_key' => $newPlainKey,
        ], 200);
    }

    /**
     * DELETE /api/admin/devices/{device}
     */
    public function destroy(Device $device): JsonResponse
    {
        $this->deviceService->deleteDevice($device);

        return response()->json([
            'message' => 'Perangkat berhasil dihapus.',
        ], 200);
    }
}
