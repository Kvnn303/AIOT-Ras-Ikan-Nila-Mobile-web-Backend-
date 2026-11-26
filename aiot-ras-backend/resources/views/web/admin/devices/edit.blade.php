<x-layouts.app title="Ubah Perangkat">
    <x-slot:header>
        Ubah Perangkat
    </x-slot:header>

    @include('web.admin.devices._form', [
        'device' => $device,
        'action' => route('web.admin.devices.update', $device),
        'method' => 'PUT',
    ])
</x-layouts.app>
