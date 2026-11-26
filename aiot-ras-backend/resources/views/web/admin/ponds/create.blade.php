<x-layouts.app title="Tambah Kolam">
    <x-slot:header>
        Tambah Kolam
    </x-slot:header>

    @include('web.admin.ponds._form', [
        'pond' => null,
        'action' => route('web.admin.ponds.store'),
        'method' => 'POST',
    ])
</x-layouts.app>
