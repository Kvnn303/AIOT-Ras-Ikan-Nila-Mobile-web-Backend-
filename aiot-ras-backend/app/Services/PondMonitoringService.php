<?php

namespace App\Services;

use App\Models\Pond;
use App\Models\SensorReading;
use App\Models\Threshold;
use App\Support\SensorParameter;
use App\Support\ThresholdEvaluator;
use Carbon\Carbon;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class PondMonitoringService
{
    /**
     * Mengambil nilai pembacaan sensor terbaru beserta status evaluasi ambang batas
     * dan status konektivitas perangkat.
     *
     * @return array<string, mixed>
     */
    public function getLatestReading(Pond $pond): array
    {
        $latestReading = $pond->latestReading;
        $thresholds = Threshold::all()->keyBy('parameter');

        $parameters = [];
        foreach (SensorParameter::all() as $param) {
            $value = $latestReading?->{$param};
            $eval = ThresholdEvaluator::evaluate($param, $value !== null ? (float) $value : null, $thresholds->get($param));

            $parameters[$param] = [
                'value' => $value !== null ? (float) $value : null,
                'label' => SensorParameter::label($param),
                'unit' => SensorParameter::unit($param),
                'status' => $eval->level,
                'direction' => $eval->direction,
                'message' => $eval->message,
            ];
        }

        $offlineMinutes = (int) config('aiot.device_offline_minutes', 5);
        $activeDevice = $pond->devices()->where('is_active', true)->latest('last_seen_at')->first();

        $isDeviceOffline = ! $activeDevice
            || $activeDevice->last_seen_at === null
            || $activeDevice->last_seen_at->lt(now()->subMinutes($offlineMinutes));

        return [
            'pond_id' => $pond->id,
            'pond_name' => $pond->name,
            'reading_id' => $latestReading?->id,
            'recorded_at' => $latestReading?->recorded_at?->toIso8601String(),
            'device_offline' => $isDeviceOffline,
            'device' => $activeDevice ? [
                'id' => $activeDevice->id,
                'name' => $activeDevice->name,
                'is_active' => (bool) $activeDevice->is_active,
                'last_seen_at' => $activeDevice->last_seen_at?->toIso8601String(),
            ] : null,
            'parameters' => $parameters,
        ];
    }

    /**
     * Mengambil riwayat pembacaan sensor dengan filter waktu dan paginasi.
     */
    public function getReadings(
        Pond $pond,
        ?string $from = null,
        ?string $to = null,
        ?string $parameter = null,
        int $perPage = 15
    ): LengthAwarePaginator {
        $query = SensorReading::where('pond_id', $pond->id);

        if (! empty($from)) {
            $query->where('recorded_at', '>=', $this->parseDateTime($from));
        }

        if (! empty($to)) {
            $query->where('recorded_at', '<=', $this->parseDateTime($to));
        }

        if (! empty($parameter) && in_array($parameter, SensorParameter::all(), true)) {
            $query->whereNotNull($parameter);
        }

        return $query->latest('recorded_at')->paginate($perPage);
    }

    /**
     * Menghasilkan agregasi data grafik time-series (rata-rata per bucket: hour/day).
     *
     * @return array<int, array<string, mixed>>
     *
     * @throws ValidationException
     */
    public function getSeries(
        Pond $pond,
        string $parameter,
        ?string $from = null,
        ?string $to = null,
        string $bucket = 'hour'
    ): array {
        if (! in_array($parameter, SensorParameter::all(), true)) {
            throw ValidationException::withMessages([
                'parameter' => 'Parameter sensor tidak valid.',
            ]);
        }

        if (! in_array($bucket, ['hour', 'day'], true)) {
            throw ValidationException::withMessages([
                'bucket' => 'Bucket grafik hanya mendukung "hour" atau "day".',
            ]);
        }

        $driver = DB::connection()->getDriverName();
        if ($driver === 'sqlite') {
            $dateExpr = $bucket === 'day'
                ? "strftime('%Y-%m-%d', recorded_at)"
                : "strftime('%Y-%m-%d %H:00:00', recorded_at)";
        } else {
            $dateExpr = $bucket === 'day'
                ? "DATE_FORMAT(recorded_at, '%Y-%m-%d')"
                : "DATE_FORMAT(recorded_at, '%Y-%m-%d %H:00:00')";
        }

        $query = SensorReading::where('pond_id', $pond->id)
            ->whereNotNull($parameter);

        if (! empty($from)) {
            $query->where('recorded_at', '>=', $this->parseDateTime($from));
        }

        if (! empty($to)) {
            $query->where('recorded_at', '<=', $this->parseDateTime($to));
        }

        $results = $query->selectRaw("
            {$dateExpr} as bucket,
            AVG({$parameter}) as average,
            MIN({$parameter}) as min_value,
            MAX({$parameter}) as max_value,
            COUNT(*) as sample_count
        ")
            ->groupBy('bucket')
            ->orderBy('bucket', 'asc')
            ->get();

        // Status tiap titik berasal dari ThresholdEvaluator agar mobile tidak
        // menghitung ulang aturan ambang batas di klien.
        $threshold = Threshold::where('parameter', $parameter)->first();

        return $results->map(function ($row) use ($parameter, $threshold) {
            $bucketCarbon = Carbon::parse($row->bucket, config('app.timezone', 'UTC'));

            return [
                'bucket_start' => $bucketCarbon->toIso8601String(),
                'avg' => round((float) $row->average, 3),
                'min' => round((float) $row->min_value, 3),
                'max' => round((float) $row->max_value, 3),
                'count' => (int) $row->sample_count,
                'status' => ThresholdEvaluator::evaluate(
                    $parameter,
                    (float) $row->average,
                    $threshold
                )->level,
            ];
        })->toArray();
    }

    /**
     * Menghasilkan ringkasan ringkas untuk kebutuhan dashboard.
     *
     * @return array<string, mixed>
     */
    public function getSummary(Pond $pond): array
    {
        $latest = $this->getLatestReading($pond);
        $activeAlertsCount = $pond->alerts()->whereNull('resolved_at')->count();

        return [
            'pond_id' => $pond->id,
            'pond_name' => $pond->name,
            'control_mode' => $pond->control_mode,
            'is_active' => (bool) $pond->is_active,
            'active_alerts_count' => $activeAlertsCount,
            'device_offline' => $latest['device_offline'],
            'device' => $latest['device'],
            'latest_reading' => [
                'recorded_at' => $latest['recorded_at'],
                'parameters' => $latest['parameters'],
            ],
        ];
    }

    /**
     * Mem-parsing string tanggal waktu secara fleksibel, termasuk jika tanda '+' pada timezone berubah menjadi spasi di query URL.
     */
    protected function parseDateTime(string $value): Carbon
    {
        if (preg_match('/T\d{2}:\d{2}:\d{2}\s+(\d{2}:\d{2})$/', $value)) {
            $value = (string) preg_replace('/(\s+)(\d{2}:\d{2})$/', '+$2', $value);
        }

        try {
            return Carbon::parse($value);
        } catch (\Throwable) {
            throw ValidationException::withMessages([
                'date' => 'Format tanggal waktu tidak valid.',
            ]);
        }
    }
}
