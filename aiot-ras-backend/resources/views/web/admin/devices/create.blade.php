<x-layouts.app title="Tambah Perangkat">
    <x-slot:header>
        Tambah Perangkat
    </x-slot:header>

    @include('web.admin.devices._form', [
        'device' => null,
        'action' => route('web.admin.devices.store'),
        'method' => 'POST',
    ])
</x-layouts.app>
