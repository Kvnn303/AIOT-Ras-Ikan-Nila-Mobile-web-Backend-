<?php

namespace App\Http\Requests\Device;

use Illuminate\Foundation\Http\FormRequest;

class UpdateDeviceRequest extends FormRequest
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
            'pond_id' => ['sometimes', 'required', 'integer', 'exists:ponds,id'],
            'name' => ['sometimes', 'required', 'string', 'max:255'],
            'is_active' => ['nullable', 'boolean'],
        ];
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'pond_id.required' => 'Kolam wajib dipilih.',
            'pond_id.integer' => 'Kolam tidak valid.',
            'pond_id.exists' => 'Kolam yang dipilih tidak ditemukan.',
            'name.required' => 'Nama perangkat wajib diisi.',
            'name.string' => 'Nama perangkat harus berupa teks.',
            'name.max' => 'Nama perangkat maksimal 255 karakter.',
            'is_active.boolean' => 'Status aktif tidak valid.',
        ];
    }

    /**
     * @return array<string, string>
     */
    public function attributes(): array
    {
        return [
            'pond_id' => 'kolam',
            'name' => 'nama perangkat',
            'is_active' => 'status aktif',
        ];
    }
}
