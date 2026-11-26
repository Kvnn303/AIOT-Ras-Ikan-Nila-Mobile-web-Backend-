<?php

namespace App\Services;

use App\Models\Threshold;
use App\Support\SensorParameter;
use App\Support\ThresholdEvaluator;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Validation\ValidationException;

class ThresholdService
{
    /**
     * Mengambil seluruh konfigurasi ambang batas global.
     *
     * @return Collection<int, Threshold>
     */
    public function listThresholds(): Collection
    {
        return Threshold::orderBy('parameter')->get();
    }

    /**
     * Menyimpan atau memperbarui konfigurasi ambang batas untuk suatu parameter.
     *
     * @param  array<string, mixed>  $data
     *
     * @throws ValidationException
     */
    public function saveThreshold(string $parameter, array $data): Threshold
    {
        if (! in_array($parameter, SensorParameter::all(), true)) {
            throw ValidationException::withMessages([
                'parameter' => 'Parameter sensor tidak valid.',
            ]);
        }

        $normalMin = isset($data['normal_min']) && $data['normal_min'] !== null ? (float) $data['normal_min'] : null;
        $normalMax = isset($data['normal_max']) && $data['normal_max'] !== null ? (float) $data['normal_max'] : null;
        $dangerMin = isset($data['danger_min']) && $data['danger_min'] !== null ? (float) $data['danger_min'] : null;
        $dangerMax = isset($data['danger_max']) && $data['danger_max'] !== null ? (float) $data['danger_max'] : null;

        // Validasi konsistensi hierarki ambang batas: danger_min <= normal_min <= normal_max <= danger_max
        if (! ThresholdEvaluator::isConsistent($normalMin, $normalMax, $dangerMin, $dangerMax)) {
            throw ValidationException::withMessages([
                'thresholds' => 'Hierarki ambang batas tidak konsisten. Urutan batas harus memenuhi: danger_min <= normal_min <= normal_max <= danger_max.',
            ]);
        }

        return Threshold::updateOrCreate(
            ['parameter' => $parameter],
            [
                'normal_min' => $normalMin,
                'normal_max' => $normalMax,
                'danger_min' => $dangerMin,
                'danger_max' => $dangerMax,
            ]
        );
    }

    /**
     * Menghapus konfigurasi ambang batas parameter.
     */
    public function deleteThreshold(Threshold $threshold): void
    {
        $threshold->delete();
    }
}
