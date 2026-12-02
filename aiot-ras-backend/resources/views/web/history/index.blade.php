<x-layouts.app title="Riwayat Pembacaan">
    <x-slot:header>
        Riwayat Pembacaan Sensor
    </x-slot:header>

    <!-- Filter Form -->
    <div class="bg-surface border border-border rounded-xl p-5 shadow-2xs mb-6">
        <form action="{{ route('web.history') }}" method="GET" class="flex flex-wrap items-end gap-3">
            <!-- Kolam -->
            <div class="min-w-[9rem] flex-1">
                <label for="pond_id" class="block text-xs font-semibold text-text mb-1">
                    Pilih Kolam
                </label>
                <select name="pond_id" id="pond_id" class="w-full text-xs font-medium rounded-lg border border-border bg-surface text-text px-3 py-2 focus:outline-none focus:ring-2 focus:ring-primary">
                    <option value="">-- Pilih Kolam --</option>
                    @foreach($ponds as $p)
                        <option value="{{ $p->id }}" {{ (string)request('pond_id') === (string)$p->id ? 'selected' : '' }}>
                            {{ $p->name }}
                        </option>
                    @endforeach
                </select>
            </div>

            <!-- Parameter -->
            <div class="min-w-[9rem] flex-1">
                <label for="parameter" class="block text-xs font-semibold text-text mb-1">
                    Parameter
                </label>
                <select name="parameter" id="parameter" class="w-full text-xs font-medium rounded-lg border border-border bg-surface text-text px-3 py-2 focus:outline-none focus:ring-2 focus:ring-primary">
                    @foreach(\App\Support\SensorParameter::all() as $paramKey)
                        <option value="{{ $paramKey }}" {{ request('parameter', 'ph') === $paramKey ? 'selected' : '' }}>
                            {{ \App\Support\SensorParameter::label($paramKey) }} ({{ \App\Support\SensorParameter::unit($paramKey) }})
                        </option>
                    @endforeach
                </select>
            </div>

            <!-- Tanggal Dari -->
            <div class="min-w-[9rem] flex-1">
                <label for="from" class="block text-xs font-semibold text-text mb-1">
                    Dari Tanggal
                </label>
                <input type="date" name="from" id="from" value="{{ request('from') }}" class="w-full text-xs font-medium rounded-lg border border-border bg-surface text-text px-3 py-2 focus:outline-none focus:ring-2 focus:ring-primary">
            </div>

            <!-- Tanggal Sampai -->
            <div class="min-w-[9rem] flex-1">
                <label for="to" class="block text-xs font-semibold text-text mb-1">
                    Sampai Tanggal
                </label>
                <input type="date" name="to" id="to" value="{{ request('to') }}" class="w-full text-xs font-medium rounded-lg border border-border bg-surface text-text px-3 py-2 focus:outline-none focus:ring-2 focus:ring-primary">
            </div>

            <!-- Tombol Filter -->
            <div class="min-w-[9rem] flex-1">
                <button type="submit" class="w-full min-h-11 py-2 px-4 rounded-lg text-xs font-semibold text-primary-contrast bg-primary hover:bg-primary/90 focus:outline-none focus:ring-2 focus:ring-primary transition shadow-2xs">
                    Terapkan Filter
                </button>
            </div>
        </form>
    </div>

    @if(!$pond)
        <x-empty-state title="Pilih kolam" description="Silakan pilih kolam terlebih dahulu untuk melihat grafik dan tabel riwayat sensor." icon="pond" />
    @else
        <!-- Bagian Grafik Riwayat -->
        @if(!empty($seriesData))
            <div class="bg-surface border border-border rounded-xl p-5 shadow-2xs mb-6"
                 x-data="{
                    chartData: {{ Js::from($seriesData) }},
                    paramLabel: '{{ \App\Support\SensorParameter::label($parameter) }}',
                    paramUnit: '{{ \App\Support\SensorParameter::unit($parameter) }}',
                    paramDecimals: {{ \App\Support\SensorParameter::decimals($parameter) }},
                    init() {
                        const isDark = document.documentElement.classList.contains('dark');
                        if (window.createRASChart) {
                            window.createRASChart('historyChartCanvas', {
                                data: this.chartData,
                                label: this.paramLabel,
                                unit: this.paramUnit,
                                decimals: this.paramDecimals,
                                isDark: isDark
                            });
                        }
                    }
                 }">
                <h3 class="text-sm font-bold text-text mb-4">
                    Grafik Agregasi Waktu ({{ \App\Support\SensorParameter::label($parameter) }})
                </h3>
                <div class="relative h-64 sm:h-72 w-full">
                    <canvas id="historyChartCanvas"></canvas>
                </div>
            </div>
        @endif

        <!-- Tabel Pembacaan Berpaginasi -->
        <div class="bg-surface border border-border rounded-xl shadow-2xs overflow-hidden">
            <div class="px-5 py-4 border-b border-border flex items-center justify-between">
                <h3 class="text-sm font-bold text-text">
                    Data Pembacaan: {{ $pond->name }} ({{ \App\Support\SensorParameter::label($parameter) }})
                </h3>
                <span class="text-xs text-muted font-medium">
                    Total: {{ $readings ? $readings->total() : 0 }} catatan
                </span>
            </div>

            @if(!$readings || $readings->isEmpty())
                <div class="p-8">
                        <x-empty-state title="Tidak ada data pembacaan" description="Tidak ditemukan catatan sensor untuk filter tanggal dan parameter yang dipilih." />
                </div>
            @else
                <div class="overflow-x-auto">
                    <table class="w-full text-left text-xs text-text table-stack">
                        <thead class="bg-surface-alt text-muted font-semibold border-b border-border uppercase tracking-wider text-xs">
                            <tr>
                                <th class="px-5 py-3">Waktu Pencatatan</th>
                                <th class="px-5 py-3">{{ \App\Support\SensorParameter::label($parameter) }}</th>
                                <th class="px-5 py-3">Satuan</th>
                                <th class="px-5 py-3">ID Perangkat</th>
                            </tr>
                        </thead>
                        <tbody class="divide-y divide-border">
                            @foreach($readings as $r)
                                <tr class="hover:bg-surface-alt/50 transition">
                                    <td class="px-5 py-3.5 font-medium text-text" data-label="Waktu Pencatatan">
                                        {{ \App\Support\TimeDisplay::wibDateTime($r->recorded_at) }} WIB
                                    </td>
                                    <td class="px-5 py-3.5 font-bold font-tabular text-sm text-text" data-label="{{ \App\Support\SensorParameter::label($parameter) }}">
                                        {{ $r->{$parameter} !== null ? \App\Support\SensorParameter::formatDisplay($parameter, (float) $r->{$parameter}) : '-' }}
                                    </td>
                                    <td class="px-5 py-3.5 text-muted" data-label="Satuan">
                                        {{ \App\Support\SensorParameter::unit($parameter) }}
                                    </td>
                                    <td class="px-5 py-3.5 text-muted" data-label="ID Perangkat">
                                        {{ $r->device_id ? '#'.$r->device_id : 'Manual / Simulasi' }}
                                    </td>
                                </tr>
                            @endforeach
                        </tbody>
                    </table>
                </div>

                <div class="px-5 py-4 border-t border-border">
                    {{ $readings->links() }}
                </div>
            @endif
        </div>
    @endif
</x-layouts.app>
