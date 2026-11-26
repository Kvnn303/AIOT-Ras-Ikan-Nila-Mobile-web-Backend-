<?php

namespace App\Http\Controllers\Web\Admin;

use App\Http\Controllers\Controller;
use App\Http\Requests\Device\StoreDeviceRequest;
use App\Http\Requests\Device\UpdateDeviceRequest;
use App\Models\Device;
use App\Models\Pond;
use App\Services\DeviceService;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\View\View;

class DeviceAdminController extends Controller
{
    public function __construct(private readonly DeviceService $deviceService) {}

    /**
     * Daftar perangkat dengan pencarian nama, filter kolam, dan paginasi.
     */
    public function index(Request $request): View
    {
        $search = trim((string) $request->query('q', ''));
        $pondId = $request->filled('pond_id') ? (int) $request->query('pond_id') : null;

        $devices = $this->deviceService->paginateDevices(
            search: $search !== '' ? $search : null,
            pondId: $pondId,
        );

        $ponds = $this->pondOptions();

        return view('web.admin.devices.index', compact('devices', 'ponds', 'search', 'pondId'));
    }

    public function create(): View
    {
        $ponds = $this->pondOptions();

        return view('web.admin.devices.create', compact('ponds'));
    }

    public function store(StoreDeviceRequest $request): RedirectResponse
    {
        $result = $this->deviceService->createDevice($this->payload($request));
        $device = $result['device'];

        return redirect()
            ->route('web.admin.devices')
            ->with('success', "Perangkat \"{$device->name}\" berhasil ditambahkan.")
            ->with('device_api_key', $result['plain_api_key'])
            ->with('device_api_key_name', $device->name);
    }

    public function edit(Device $device): View
    {
        $ponds = $this->pondOptions();

        return view('web.admin.devices.edit', compact('device', 'ponds'));
    }

    public function update(UpdateDeviceRequest $request, Device $device): RedirectResponse
    {
        $this->deviceService->updateDevice($device, $this->payload($request));

        return redirect()
            ->route('web.admin.devices')
            ->with('success', "Perangkat \"{$device->name}\" berhasil diperbarui.");
    }

    /**
     * Membalik status aktif/nonaktif perangkat.
     */
    public function updateStatus(Device $device): RedirectResponse
    {
        $activating = ! $device->is_active;

        $this->deviceService->updateDevice($device, ['is_active' => $activating]);

        $statusText = $activating ? 'diaktifkan' : 'dinonaktifkan';

        return redirect()
            ->route('web.admin.devices')
            ->with('success', "Perangkat \"{$device->name}\" berhasil {$statusText}.");
    }

    /**
     * Memutar kunci API. Kunci baru hanya ditampilkan sekali lewat flash session.
     */
    public function rotateKey(Device $device): RedirectResponse
    {
        $newPlainKey = $this->deviceService->rotateKey($device);

        return redirect()
            ->route('web.admin.devices')
            ->with('success', "Kunci perangkat \"{$device->name}\" berhasil diputar. Kunci lama tidak berlaku lagi.")
            ->with('device_api_key', $newPlainKey)
            ->with('device_api_key_name', $device->name);
    }

    public function destroy(Device $device): RedirectResponse
    {
        $this->deviceService->deleteDevice($device);

        return redirect()
            ->route('web.admin.devices')
            ->with('success', "Perangkat \"{$device->name}\" berhasil dihapus.");
    }

    /**
     * Hanya kolam, nama, dan status aktif yang dapat diubah dari web.
     * Kunci API tidak pernah diisi manual dan hanya berubah lewat putar kunci.
     *
     * @return array<string, mixed>
     */
    private function payload(StoreDeviceRequest|UpdateDeviceRequest $request): array
    {
        return [
            'pond_id' => (int) $request->validated('pond_id'),
            'name' => $request->validated('name'),
            'is_active' => $request->boolean('is_active'),
        ];
    }

    /**
     * @return Collection<int, Pond>
     */
    private function pondOptions()
    {
        return Pond::query()->orderBy('name')->get(['id', 'name']);
    }
}
