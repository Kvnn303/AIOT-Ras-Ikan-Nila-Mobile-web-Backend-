<x-layouts.app title="Ubah Kolam">
    <x-slot:header>
        Ubah Kolam
    </x-slot:header>

    @include('web.admin.ponds._form', [
        'pond' => $pond,
        'action' => route('web.admin.ponds.update', $pond),
        'method' => 'PUT',
    ])
</x-layouts.app>
