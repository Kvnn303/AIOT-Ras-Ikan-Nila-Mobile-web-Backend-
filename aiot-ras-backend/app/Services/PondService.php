<?php

namespace App\Services;

use App\Models\Pond;
use App\Models\Threshold;
use App\Support\SensorParameter;
use App\Support\ThresholdEvaluator;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Validation\ValidationException;

class PondService
{
    public const STATUS_NORMAL = 'normal';

    public const STATUS_WARNING = 'warning';

    public const STATUS_DANGER = 'danger';

    public const STATUS_OFFLINE = 'offline';

    public const STATUS_NO_DATA = 'no_data';

    public const DISPLAY_STATUSES = [
        self::STATUS_NORMAL,
        self::STATUS_WARNING,
        self::STATUS_DANGER,
        self::STATUS_OFFLINE,
        self::STATUS_NO_DATA,
    ];

    /**
     * Mengambil daftar kolam dengan kalkulasi status ringkasan tanpa N+1.
     *
     * @return Collection<int, Pond>
     */
    public function listPonds(bool $onlyActive = false): Collection
    {
        $thresholds = Threshold::all()->keyBy('parameter');
        $query = Pond::withCount(['devices', 'activeAlerts'])
            ->with(['latestReading', 'latestActiveDevice']);

        if ($onlyActive) {
            $query->where('is_active', true);
        }

        $ponds = $query->latest('id')->get();

        foreach ($ponds as $pond) {
            $reading = $pond->latestReading;
            $parameterStatuses = [];
            $worstLevel = self::STATUS_NORMAL;

            if ($reading) {
                foreach (SensorParameter::all() as $param) {
                    $value = $reading->{$param};

                    if ($value === null) {
                        $parameterStatuses[$param] = null;

                        continue;
                    }

                    $threshold = $thresholds->get($param);
                    $eval = ThresholdEvaluator::evaluate($param, (float) $value, $threshold);
                    $parameterStatuses[$param] = $eval->level;

                    if ($eval->level === self::STATUS_DANGER) {
                        $worstLevel = self::STATUS_DANGER;
                    } elseif ($eval->level === self::STATUS_WARNING && $worstLevel !== self::STATUS_DANGER) {
                        $worstLevel = self::STATUS_WARNING;
                    }
                }

                $pond->setAttribute('computed_overall_status', $worstLevel);
                $pond->setAttribute('computed_last_reading_at', $reading->recorded_at?->toIso8601String());
            } else {
                foreach (SensorParameter::all() as $param) {
                    $parameterStatuses[$param] = null;
                }

                $pond->setAttribute('computed_overall_status', null);
                $pond->setAttribute('computed_last_reading_at', null);
            }

            $device = $pond->latestActiveDevice;
            $isOffline = ! $device || ! $device->isOnline();
            $pond->setAttribute('computed_device_offline', $isOffline);
            $pond->setAttribute('computed_parameter_statuses', $parameterStatuses);

            // Satu status akhir per kolam sesuai DESIGN.md 5.1:
            // Belum ada data > Offline > Bahaya > Waspada > Normal.
            $displayStatus = match (true) {
                $reading === null => self::STATUS_NO_DATA,
                $isOffline => self::STATUS_OFFLINE,
                default => $worstLevel,
            };
            $pond->setAttribute('computed_display_status', $displayStatus);
        }

        return $ponds;
    }

    /**
     * Daftar kolam untuk halaman admin: pencarian nama, filter status, paginasi.
     */
    public function paginatePonds(?string $search = null, ?bool $isActive = null, int $perPage = 10): LengthAwarePaginator
    {
        return Pond::query()
            ->when($search !== null && $search !== '', fn ($query) => $query->where('name', 'like', '%'.$search.'%'))
            ->when($isActive !== null, fn ($query) => $query->where('is_active', $isActive))
            ->withCount(['devices', 'readings'])
            ->latest('id')
            ->paginate($perPage)
            ->withQueryString();
    }

    /**
     * Membuat kolam baru.
     *
     * @param  array<string, mixed>  $data
     */
    public function createPond(array $data): Pond
    {
        return Pond::create($data);
    }

    /**
     * Memperbarui data kolam.
     *
     * @param  array<string, mixed>  $data
     */
    public function updatePond(Pond $pond, array $data): Pond
    {
        $pond->update($data);

        return $pond->fresh();
    }

    /**
     * Menghapus kolam. Kolam yang masih memiliki perangkat atau data pembacaan
     * tidak boleh dihapus agar riwayat monitoring tidak hilang.
     *
     * @throws ValidationException
     */
    public function deletePond(Pond $pond): void
    {
        if ($pond->devices()->exists() || $pond->readings()->exists()) {
            throw ValidationException::withMessages([
                'pond' => 'Kolam tidak dapat dihapus karena masih memiliki perangkat atau data pembacaan. Nonaktifkan kolam ini sebagai gantinya.',
            ]);
        }

        $pond->delete();
    }
}
