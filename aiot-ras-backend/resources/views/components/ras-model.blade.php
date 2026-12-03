@props([
    'mode' => 'demo',
])

@php
    $dataPath = resource_path('js/ras-model-data.json');
    $data = is_file($dataPath)
        ? json_decode((string) file_get_contents($dataPath), true)
        : [];
    $parts = $data['parts'] ?? [];
    $points = $data['points'] ?? [];
@endphp

<section {{ $attributes->merge(['class' => 'scroll-mt-20 border-t border-border']) }}
         aria-labelledby="judul-model-3d"
         data-ras-model
         data-ras-model-mode="{{ $mode }}">
    <div class="mx-auto w-full max-w-6xl px-4 py-12 sm:px-6 sm:py-16">
        <div class="flex flex-wrap items-start justify-between gap-3">
            <div class="min-w-0">
                <h2 id="judul-model-3d" class="text-xl font-semibold text-text sm:text-2xl">
                    Model 3D sistem
                </h2>
                <p class="mt-2 max-w-prose text-sm text-muted">
                    Gambaran rancangan alur air dan penempatan perangkat pada sistem resirkulasi.
                    Seluruh nilai pada model ini adalah contoh, bukan data kolam nyata.
                </p>
            </div>
            <span class="inline-flex items-center gap-1.5 rounded-full border border-primary bg-primary-tint px-3 py-1 text-xs font-semibold text-primary">
                <x-icon name="eye" size="w-3.5 h-3.5" />
                Mode contoh
            </span>
        </div>

        <div class="ras-model-layout mt-8">
            <div class="min-w-0">
                <div class="ras-model-stage" data-ras-model-stage>
                    <canvas class="ras-model-canvas"
                            data-ras-model-canvas
                            tabindex="0"
                            role="img"
                            aria-label="Model 3D contoh sistem RAS: kolam utama, empat bak filter, sump, blower, kolam cadangan, dan titik perangkat. Gunakan tombol panah untuk memutar, tombol plus dan minus untuk memperbesar.">
                        Model 3D contoh sistem RAS. Daftar titik perangkat tersedia di panel samping atau di bawah model.
                    </canvas>

                    <div class="ras-model-labels" data-ras-model-labels aria-hidden="true"></div>

                    <div class="ras-model-status" data-ras-model-status role="status" aria-live="polite">
                        <p class="max-w-sm text-sm text-muted" data-ras-model-status-text>
                            Model 3D dimuat saat mendekati layar. Anda juga dapat menekan tombol di bawah.
                        </p>
                        <button type="button"
                                class="mt-3 inline-flex min-h-11 items-center gap-2 rounded-xl bg-primary px-4 py-2.5 text-sm font-semibold text-primary-contrast"
                                data-ras-model-load>
                            <x-icon name="eye" size="w-4 h-4" />
                            Lihat model 3D
                        </button>
                    </div>
                </div>

                <div class="ras-model-toolbar" data-ras-model-controls hidden>
                    <div class="flex flex-wrap items-center gap-2" role="group" aria-label="Sudut pandang model">
                        <button type="button" class="ras-model-button" data-ras-model-view="perspective" aria-pressed="true">
                            Perspektif
                        </button>
                        <button type="button" class="ras-model-button" data-ras-model-view="top" aria-pressed="false">
                            Tampak atas
                        </button>
                    </div>

                    <div class="mt-2 flex flex-wrap items-center gap-2" role="group" aria-label="Lapisan model">
                        <button type="button" class="ras-model-button" data-ras-model-toggle="points" aria-pressed="true">
                            Titik IoT
                        </button>
                        <button type="button" class="ras-model-button" data-ras-model-toggle="labels" aria-pressed="true">
                            Label
                        </button>
                        <button type="button" class="ras-model-button" data-ras-model-toggle="flow" aria-pressed="true">
                            Aliran air
                        </button>
                        <button type="button" class="ras-model-button" data-ras-model-interaction aria-pressed="false">
                            Aktifkan interaksi
                        </button>
                    </div>

                    <p class="mt-2 text-xs text-muted">
                        Geser untuk memutar. Pada layar sentuh, gunakan dua jari atau tombol
                        <span class="font-semibold text-text">Aktifkan interaksi</span>.
                        Roda tetikus memperbesar setelah kanvas diklik atau difokuskan.
                    </p>
                </div>

                <p class="mt-3 text-xs text-muted">
                    Keterangan: nomor menandai titik perangkat. Warna hanya pembeda, bukan status.
                    Model ini tidak menampilkan nomor pin maupun ambang batas.
                </p>
            </div>

            <aside class="ras-model-panel" aria-label="Keterangan titik perangkat">
                <div class="ras-model-info" data-ras-model-info>
                    <p class="text-sm text-muted" data-ras-model-info-empty>
                        Pilih nomor titik untuk melihat lokasi dan fungsinya.
                    </p>
                    <div data-ras-model-info-detail hidden aria-live="polite">
                        <p class="text-base font-semibold leading-snug text-text" data-ras-model-info-name></p>
                        <p class="mt-1.5 inline-flex items-center gap-1.5 rounded-full border border-warning bg-warning-bg px-2.5 py-1 text-xs font-semibold text-warning-on"
                           data-ras-model-info-optional
                           hidden>
                            <x-icon name="alert-triangle" size="w-3.5 h-3.5" />
                            Rancangan opsional
                        </p>
                        <dl class="mt-3 space-y-3">
                            <div>
                                <dt class="text-xs font-semibold uppercase tracking-wide text-muted">Lokasi</dt>
                                <dd class="mt-1 text-sm leading-relaxed text-text" data-ras-model-info-location></dd>
                            </div>
                            <div>
                                <dt class="text-xs font-semibold uppercase tracking-wide text-muted">Fungsi</dt>
                                <dd class="mt-1 text-sm leading-relaxed text-text" data-ras-model-info-function></dd>
                            </div>
                        </dl>
                    </div>
                </div>

                <p class="mt-5 text-xs font-semibold uppercase tracking-wide text-muted">
                    {{ count($points) }} titik perangkat
                </p>
                <ul class="ras-model-point-list mt-2" role="list">
                    @foreach($points as $point)
                        <li>
                            <button type="button"
                                    class="ras-model-point-row"
                                    data-ras-point="{{ $point['n'] }}"
                                    aria-pressed="false">
                                <span class="ras-model-point-number">{{ $point['n'] }}</span>
                                <span class="min-w-0 text-left text-sm text-text">{{ $point['name'] }}</span>
                            </button>
                        </li>
                    @endforeach
                </ul>

                @if($parts !== [])
                    <p class="mt-5 text-xs font-semibold uppercase tracking-wide text-muted">Bagian utama</p>
                    <ul class="mt-2 flex flex-wrap gap-1.5" role="list">
                        @foreach($parts as $part)
                            <li class="rounded-full border border-border bg-surface-alt px-2.5 py-1 text-xs text-muted">
                                {{ $part['name'] }}
                            </li>
                        @endforeach
                    </ul>
                @endif
            </aside>
        </div>
    </div>
</section>
