<?php

namespace App\Services;

use App\Models\Device;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Support\Str;

class DeviceService
{
    /**
     * Daftar perangkat untuk halaman admin: pencarian nama, filter kolam, paginasi.
     */
    public function paginateDevices(?string $search = null, ?int $pondId = null, int $perPage = 10): LengthAwarePaginator
    {
        return Device::query()
            ->with('pond')
            ->when($search !== null && $search !== '', fn ($query) => $query->where('name', 'like', '%'.$search.'%'))
            ->when($pondId !== null, fn ($query) => $query->where('pond_id', $pondId))
            ->latest('id')
            ->paginate($perPage)
            ->withQueryString();
    }

    /**
     * Mengambil daftar perangkat (opsional filter berdasarkan kolam).
     *
     * @return Collection<int, Device>
     */
    public function listDevices(?int $pondId = null): Collection
    {
        $query = Device::with('pond');

        if ($pondId !== null) {
            $query->where('pond_id', $pondId);
        }

        return $query->latest('id')->get();
    }

    /**
     * Membuat perangkat baru dan menghasilkan API Key yang hanya ditampilkan sekali.
     *
     * @param  array<string, mixed>  $data
     * @return array{device: Device, plain_api_key: string}
     */
    public function createDevice(array $data): array
    {
        $plainApiKey = Str::random(64);
        $hash = hash('sha256', $plainApiKey);

        $device = Device::create([
            'pond_id' => $data['pond_id'],
            'name' => $data['name'],
            'api_key_hash' => $hash,
            'is_active' => $data['is_active'] ?? true,
        ]);

        return [
            'device' => $device,
            'plain_api_key' => $plainApiKey,
        ];
    }

    /**
     * Memperbarui informasi nama, relasi kolam, atau status aktif perangkat.
     *
     * @param  array<string, mixed>  $data
     */
    public function updateDevice(Device $device, array $data): Device
    {
        $device->update($data);

        return $device->fresh();
    }

    /**
     * Memutar ulang (rotate) API Key perangkat.
     * Menghasilkan kunci acak baru dan mengembalikan string kunci aslinya sekali saja.
     */
    public function rotateKey(Device $device): string
    {
        $plainApiKey = Str::random(64);
        $hash = hash('sha256', $plainApiKey);

        $device->update([
            'api_key_hash' => $hash,
        ]);

        return $plainApiKey;
    }

    /**
     * Menghapus perangkat.
     */
    public function deleteDevice(Device $device): void
    {
        $device->delete();
    }
}
