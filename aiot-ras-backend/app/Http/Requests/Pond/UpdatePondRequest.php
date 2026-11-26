<?php

namespace App\Http\Requests\Pond;

use App\Models\Pond;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class UpdatePondRequest extends FormRequest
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
            'name' => ['sometimes', 'required', 'string', 'max:255'],
            'location' => ['nullable', 'string', 'max:255'],
            'control_mode' => ['nullable', 'string', Rule::in([Pond::MODE_AUTO, Pond::MODE_MANUAL])],
            'is_active' => ['nullable', 'boolean'],
        ];
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'name.required' => 'Nama kolam wajib diisi.',
            'name.string' => 'Nama kolam harus berupa teks.',
            'name.max' => 'Nama kolam maksimal 255 karakter.',
            'location.string' => 'Lokasi harus berupa teks.',
            'location.max' => 'Lokasi maksimal 255 karakter.',
            'control_mode.in' => 'Mode kontrol tidak valid.',
            'is_active.boolean' => 'Status aktif tidak valid.',
        ];
    }

    /**
     * @return array<string, string>
     */
    public function attributes(): array
    {
        return [
            'name' => 'nama kolam',
            'location' => 'lokasi',
            'control_mode' => 'mode kontrol',
            'is_active' => 'status aktif',
        ];
    }
}
