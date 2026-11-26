<x-layouts.app title="Tambah Pengguna">
    <x-slot:header>
        Tambah Pengguna
    </x-slot:header>

    @include('web.admin.users._form', [
        'user' => null,
        'action' => route('web.admin.users.store'),
        'method' => 'POST',
    ])
</x-layouts.app>
