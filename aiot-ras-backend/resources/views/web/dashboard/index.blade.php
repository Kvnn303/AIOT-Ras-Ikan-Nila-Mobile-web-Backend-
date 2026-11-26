<x-layouts.app title="Dasbor Pemantauan">
    <x-slot:header>
        Dasbor Pemantauan Kolam
    </x-slot:header>

    <!-- Jalur ringkasan status kolam (DESIGN.md 6.5a) -->
    <div class="mb-8">
        <div class="flex items-baseline justify-between mb-3">
            <h2 class="text-sm font-semibold text-text">
                Ringkasan Status Kolam
            </h2>
            <span class="text-xs text-muted font-tabular">{{ $summary['total'] }} kolam</span>
        </div>

        <div class="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-5 gap-3 sm:gap-4">
            @php
            $summaryTiles = [
                ['key' => 'normal', 'label' => 'Normal', 'icon' => 'check-circle', 'class' => 'border-normal/30', 'text' => 'text-normal', 'iconClass' => 'text-normal'],
                ['key' => 'warning', 'label' => 'Waspada', 'icon' => 'alert-triangle', 'class' => 'border-warning/30', 'text' => 'text-warning', 'iconClass' => 'text-warning'],
                ['key' => 'danger', 'label' => 'Bahaya', 'icon' => 'x-circle', 'class' => 'border-danger/30', 'text' => 'text-danger', 'iconClass' => 'text-danger'],
                ['key' => 'offline', 'label' => 'Offline', 'icon' => 'wifi-off', 'class' => 'border-offline/30', 'text' => 'text-offline', 'iconClass' => 'text-offline'],
                ['key' => 'no_data', 'label' => 'Belum ada data', 'icon' => 'clock', 'class' => 'border-border', 'text' => 'text-muted', 'iconClass' => 'text-muted'],
            ];
            @endphp

            @foreach($summaryTiles as $tile)
                @php($count = $summary[$tile['key']] ?? 0)
                <div class="bg-surface border {{ $tile['class'] }} rounded-2xl p-4 shadow-2xs">
                    <span class="text-xs {{ $tile['text'] }} block mb-1 flex items-center gap-1">
                        <x-icon :name="$tile['icon']" size="w-3.5 h-3.5" :class="$tile['iconClass']" />
                        {{ $tile['label'] }}
                    </span>
                    <div class="flex items-baseline gap-2">
                        <span class="text-2xl font-bold font-tabular {{ $tile['text'] }}">{{ $count }}</span>
                        <span class="text-xs text-muted">kolam</span>
                    </div>
                </div>
            @endforeach
        </div>
    </div>

    <!-- Grid Kartu Kolam -->
    <div>
        <div class="flex items-center justify-between mb-4">
            <h2 class="text-base font-bold text-text">
                Daftar Kolam Pemantauan
            </h2>
            <a href="{{ route('web.ponds.index') }}" class="text-xs font-semibold text-primary hover:underline">
                Lihat Semua &rarr;
            </a>
        </div>

        @if($ponds->isEmpty())
            <x-empty-state title="Belum Ada Kolam" description="Belum ada data kolam yang didaftarkan dalam sistem." />
        @else
            <div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-5">
                @foreach($ponds as $pond)
                    <x-pond-card :pond="$pond" />
                @endforeach
            </div>
        @endif
    </div>
</x-layouts.app>
