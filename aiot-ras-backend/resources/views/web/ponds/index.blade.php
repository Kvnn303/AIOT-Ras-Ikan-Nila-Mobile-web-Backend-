<x-layouts.app title="Daftar Kolam">
    <x-slot:header>
        Daftar Kolam Pemantauan
    </x-slot:header>

    <div class="mb-6 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
            <h2 class="text-xl font-bold text-text">Semua Kolam</h2>
            <p class="text-xs text-muted mt-0.5">
                Total {{ $ponds->count() }} kolam tercatat dalam sistem
            </p>
        </div>
    </div>

    @if($ponds->isEmpty())
        <x-empty-state title="Belum Ada Kolam" description="Tidak ada kolam yang tersedia untuk dipantau." />
    @else
        <div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-5">
            @foreach($ponds as $pond)
                <x-pond-card :pond="$pond" />
            @endforeach
        </div>
    @endif
</x-layouts.app>
