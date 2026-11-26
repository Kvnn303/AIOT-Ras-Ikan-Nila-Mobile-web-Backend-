<?php

namespace App\Http\Requests\Threshold;

use App\Support\SensorParameter;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class SaveThresholdRequest extends FormRequest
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
            'parameter' => ['sometimes', 'required', 'string', Rule::in(SensorParameter::all())],
            'normal_min' => ['nullable', 'numeric'],
            'normal_max' => ['nullable', 'numeric'],
            'danger_min' => ['nullable', 'numeric'],
            'danger_max' => ['nullable', 'numeric'],
        ];
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'parameter.required' => 'Parameter sensor wajib diisi.',
            'parameter.in' => 'Parameter sensor tidak valid.',
            'normal_min.numeric' => 'Batas bawah normal harus berupa angka.',
            'normal_max.numeric' => 'Batas atas normal harus berupa angka.',
            'danger_min.numeric' => 'Batas bawah bahaya harus berupa angka.',
            'danger_max.numeric' => 'Batas atas bahaya harus berupa angka.',
        ];
    }

    /**
     * @return array<string, string>
     */
    public function attributes(): array
    {
        return [
            'parameter' => 'parameter sensor',
            'normal_min' => 'batas bawah normal',
            'normal_max' => 'batas atas normal',
            'danger_min' => 'batas bawah bahaya',
            'danger_max' => 'batas atas bahaya',
        ];
    }
}
