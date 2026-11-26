<?php

namespace App\Http\Requests\Device;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Validator;

class StoreReadingRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'ph' => ['nullable', 'numeric', 'between:0,14'],
            'temperature' => ['nullable', 'numeric', 'min:0'],
            'ammonia' => ['nullable', 'numeric', 'min:0'],
            'turbidity' => ['nullable', 'numeric', 'min:0'],
            'water_level' => ['nullable', 'numeric', 'between:0,100'],
            'dissolved_oxygen' => ['nullable', 'numeric', 'min:0'],
            'recorded_at' => ['nullable', 'date'],
        ];
    }

    /**
     * Pastikan minimal satu parameter sensor dikirimkan.
     */
    public function withValidator(Validator $validator): void
    {
        $validator->after(function (Validator $validator) {
            $parameters = ['ph', 'temperature', 'ammonia', 'turbidity', 'water_level', 'dissolved_oxygen'];
            $hasAny = false;

            foreach ($parameters as $param) {
                if ($this->has($param) && $this->input($param) !== null) {
                    $hasAny = true;
                    break;
                }
            }

            if (! $hasAny) {
                $validator->errors()->add('parameters', 'Minimal satu nilai parameter sensor wajib dikirimkan.');
            }
        });
    }

    /**
     * Pesan validasi berbahasa Indonesia.
     *
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'ph.numeric' => 'Nilai pH harus berupa angka.',
            'ph.between' => 'Nilai pH harus berada dalam rentang 0 sampai 14.',
            'temperature.numeric' => 'Nilai suhu harus berupa angka.',
            'temperature.min' => 'Nilai suhu tidak boleh kurang dari 0.',
            'ammonia.numeric' => 'Nilai amonia harus berupa angka.',
            'ammonia.min' => 'Nilai amonia tidak boleh kurang dari 0.',
            'turbidity.numeric' => 'Nilai kekeruhan harus berupa angka.',
            'turbidity.min' => 'Nilai kekeruhan tidak boleh kurang dari 0.',
            'water_level.numeric' => 'Nilai level air harus berupa angka.',
            'water_level.between' => 'Nilai level air harus berada dalam rentang 0 sampai 100.',
            'dissolved_oxygen.numeric' => 'Nilai oksigen terlarut (DO) harus berupa angka.',
            'dissolved_oxygen.min' => 'Nilai oksigen terlarut (DO) tidak boleh kurang dari 0.',
            'recorded_at.date' => 'Format waktu perekaman tidak valid.',
        ];
    }
}
