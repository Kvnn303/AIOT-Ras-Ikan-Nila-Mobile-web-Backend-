<x-layouts.app title="Dasbor Pemantauan">
    <x-slot:header>
        Dasbor Pemantauan Kolam
    </x-slot:header>

    @php
        $healthStatus = match (true) {
            $summary['total'] === 0 => 'no_data',
            $summary['danger'] > 0 => 'danger',
            $summary['warning'] > 0 => 'warning',
            $summary['offline'] > 0 => 'offline',
            $summary['no_data'] === $summary['total'] => 'no_data',
            default => 'normal',
        };
        $healthPercent = $summary['total'] > 0
            ? round(($summary['normal'] / $summary['total']) * 100, 1)
            : 0;
        $updatedAt = now()->timezone('Asia/Jakarta')->locale('id')->translatedFormat('l, d M Y · H:i');
    @endphp

    <section class="dashboard-hero relative isolate rounded-3xl bg-primary text-primary-contrast px-5 py-5 sm:px-7 sm:py-6 overflow-hidden"
             data-testid="dashboard-hero" aria-labelledby="dashboard-hero-title">
        <svg class="pointer-events-none absolute right-0 top-0 h-full w-2/3 max-w-xl" viewBox="0 0 520 180" fill="none" aria-hidden="true" style="opacity: .08">
            <path d="M520 26C430 26 430 74 340 74S250 26 160 26 70 74 0 74" stroke="currentColor" stroke-width="2"/>
            <path d="M520 62C430 62 430 110 340 110S250 62 160 62 70 110 0 110" stroke="currentColor" stroke-width="2"/>
            <path d="M520 98C430 98 430 146 340 146S250 98 160 98 70 146 0 146" stroke="currentColor" stroke-width="2"/>
        </svg>

        <div class="relative z-10 max-w-2xl">
            <p class="text-xs font-medium text-primary-contrast/90">Ringkasan operasional</p>
            <h2 id="dashboard-hero-title" class="mt-1 text-xl sm:text-2xl font-semibold leading-tight">
                Kondisi kolam
            </h2>
            <p class="mt-2 inline-flex items-center gap-2 text-xs text-primary-contrast/90" data-testid="dashboard-updated">
                <x-icon name="clock" size="w-4 h-4" />
                Diperbarui {{ $updatedAt }} WIB
            </p>
        </div>

        <div class="dashboard-health-card relative z-10 -mb-12 mt-5 rounded-2xl border border-border bg-surface p-4 sm:p-5 shadow-2xs sm:flex sm:items-center sm:gap-5"
             data-testid="dashboard-health-card">
            <div class="flex items-center gap-4 sm:flex-1">
                <div class="dashboard-health-ring shrink-0 rounded-full p-2" role="img"
                     aria-label="Kolam normal: {{ $summary['normal'] }} dari {{ $summary['total'] }}"
                     style="--health-progress: {{ $healthPercent }}%;">
                    <div class="flex h-16 w-16 flex-col items-center justify-center rounded-full bg-surface text-center">
                        <span class="font-tabular text-lg font-bold leading-tight text-text">{{ $summary['normal'] }}/{{ $summary['total'] }}</span>
                        <span class="text-xs font-medium text-muted">Normal</span>
                    </div>
                </div>
                <div class="min-w-0">
                    <p class="text-xs font-medium text-muted">Kesehatan kolam</p>
                    <p class="mt-1 text-sm font-semibold text-text">{{ $summary['normal'] }} dari {{ $summary['total'] }} kolam normal</p>
                    <div class="mt-2">
                        <x-status-chip :status="$healthStatus" size="sm" />
                    </div>
                </div>
            </div>
        </div>
    </section>

    <!-- Jalur ringkasan status kolam (DESIGN.md 6.5a) -->
    <div class="mb-8 mt-16">
        <div class="flex items-baseline justify-between mb-3">
            <h2 class="text-base font-semibold text-text">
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
                <div class="dashboard-summary-card bg-surface border {{ $tile['class'] }} rounded-2xl p-4 shadow-2xs" data-testid="dashboard-summary-{{ str_replace('_', '-', $tile['key']) }}">
                    <span class="text-xs {{ $tile['text'] }} mb-1 flex min-w-0 items-center gap-2">
                        <x-icon :name="$tile['icon']" size="w-4 h-4" :class="$tile['iconClass']" />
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
            <h2 class="text-base font-semibold text-text">
                Daftar Kolam Pemantauan
            </h2>
            <a href="{{ route('web.ponds.index') }}" class="text-xs font-semibold text-primary hover:underline">
                Lihat Semua &rarr;
            </a>
        </div>

        @if($ponds->isEmpty())
            <x-empty-state title="Belum ada kolam" description="Kolam yang terdaftar akan muncul di sini." />
        @else
            <div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-5">
                @foreach($ponds as $pond)
                    <x-pond-card :pond="$pond" />
                @endforeach
            </div>
        @endif
    </div>
</x-layouts.app>
