<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">

    <title>AIoT RAS - Pemantauan Kualitas Air Kolam Nila</title>
    <meta name="description" content="Sistem monitoring kolam terpal ikan nila dengan recirculating aquaculture system (RAS) berbasis AIoT: pH, suhu, amonia, kekeruhan, oksigen terlarut, dan level air.">
    <meta name="theme-color" content="{{ config('aiot.theme_color') }}">
    <link rel="icon" type="image/png" href="{{ asset('images/logo.png') }}">

    @vite(['resources/css/app.css', 'resources/js/app.js'])

    <script>
        // Terapkan tema tersimpan sebelum halaman digambar agar tidak berkedip.
        (function () {
            try {
                var saved = localStorage.getItem('theme');
                var prefersDark = window.matchMedia('(prefers-color-scheme: dark)').matches;
                if (saved === 'dark' || (!saved && prefersDark)) {
                    document.documentElement.classList.add('dark');
                    document.documentElement.setAttribute('data-theme', 'dark');
                } else {
                    document.documentElement.classList.remove('dark');
                    document.documentElement.removeAttribute('data-theme');
                }
            } catch (e) {
                // Penyimpanan peramban tidak tersedia: tetap pakai tema terang.
            }
        })();
    </script>
</head>
<body class="bg-bg text-text min-h-screen antialiased"
      x-data="{
          isDark: document.documentElement.classList.contains('dark'),
          toggleTheme() {
              this.isDark = !this.isDark;
              if (this.isDark) {
                  document.documentElement.classList.add('dark');
                  document.documentElement.setAttribute('data-theme', 'dark');
                  try { localStorage.setItem('theme', 'dark'); } catch (e) {}
              } else {
                  document.documentElement.classList.remove('dark');
                  document.documentElement.removeAttribute('data-theme');
                  try { localStorage.setItem('theme', 'light'); } catch (e) {}
              }
          }
      }">

    <a href="#konten"
       class="sr-only focus:not-sr-only focus:absolute focus:left-4 focus:top-4 focus:z-50 focus:rounded-xl focus:bg-primary focus:px-4 focus:py-2.5 focus:text-sm focus:font-semibold focus:text-primary-contrast">
        Lewati ke konten utama
    </a>

    {{-- Bilah atas --}}
    <header class="sticky top-0 z-30 border-b border-border bg-surface/95 backdrop-blur">
        <div class="mx-auto flex h-16 w-full max-w-6xl items-center justify-between gap-3 px-4 sm:px-6">
            <div class="flex min-w-0 items-center gap-2.5">
                <x-logo size="sm" />
                <div class="min-w-0">
                    <span class="block whitespace-nowrap text-sm font-bold leading-tight text-text">AIoT RAS</span>
                    <span class="block whitespace-nowrap text-xs leading-tight text-muted">Monitoring Kolam</span>
                </div>
            </div>

            <div class="flex items-center gap-2">
                <button type="button"
                        @click="toggleTheme()"
                        :aria-label="isDark ? 'Ganti ke tema terang' : 'Ganti ke tema gelap'"
                        :title="isDark ? 'Ganti ke tema terang' : 'Ganti ke tema gelap'"
                        class="inline-flex h-11 w-11 items-center justify-center rounded-xl border border-border bg-surface text-muted transition-colors duration-150 hover:bg-surface-alt hover:text-text focus:outline-none focus-visible:ring-2 focus-visible:ring-primary">
                    <span x-show="!isDark"><x-icon name="moon" size="w-5 h-5" /></span>
                    <span x-show="isDark" x-cloak><x-icon name="sun" size="w-5 h-5" /></span>
                </button>

                <nav aria-label="Navigasi utama">
                    <a href="{{ route('login') }}"
                       class="inline-flex h-11 items-center justify-center rounded-xl bg-primary px-4 text-sm font-semibold text-primary-contrast transition-colors duration-150 hover:bg-primary/90 focus:outline-none focus-visible:ring-2 focus-visible:ring-primary focus-visible:ring-offset-2">
                        Masuk
                    </a>
                </nav>
            </div>
        </div>
    </header>

    <main id="konten" tabindex="-1">

        {{-- Hero --}}
        <section class="mx-auto w-full max-w-6xl px-4 pb-12 pt-10 sm:px-6 sm:pt-16 lg:grid lg:grid-cols-2 lg:items-center lg:gap-12">
            <div>
                <p class="text-xs font-semibold uppercase tracking-wider text-primary">
                    Sistem Monitoring Kolam Terpal
                </p>
                <h1 class="mt-3 text-3xl font-bold leading-tight text-text sm:text-4xl">
                    Pantau kualitas air kolam nila Anda secara real-time
                </h1>
                <p class="mt-4 max-w-prose text-sm leading-relaxed text-muted">
                    Sistem monitoring kolam terpal ikan nila dengan recirculating aquaculture system (RAS) berbasis AIoT
                    yang menampilkan kondisi air terkini beserta peringatan ketika nilainya keluar dari rentang normal.
                </p>

                <div class="mt-6 flex flex-wrap items-center gap-3">
                    <a href="{{ route('login') }}"
                       class="inline-flex items-center justify-center rounded-xl bg-primary px-5 py-3 text-sm font-semibold text-primary-contrast transition-colors duration-150 hover:bg-primary/90 focus:outline-none focus-visible:ring-2 focus-visible:ring-primary focus-visible:ring-offset-2">
                        Masuk
                    </a>
                    <a href="#cara-kerja"
                       class="inline-flex items-center justify-center gap-2 rounded-xl border border-border bg-surface px-5 py-3 text-sm font-semibold text-text transition-colors duration-150 hover:bg-surface-alt focus:outline-none focus-visible:ring-2 focus-visible:ring-primary">
                        Lihat cara kerja
                        <x-icon name="chevron-down" size="w-4 h-4" class="text-muted" />
                    </a>
                </div>

                <p class="mt-4 text-xs text-muted">
                    Halaman ini hanya menjelaskan sistem. Data kolam hanya dapat dilihat setelah masuk.
                </p>
            </div>

            {{-- Diagram alur: sensor -> server -> ambang batas -> peringatan -> dasbor --}}
            <div class="mx-auto mt-10 w-full max-w-[360px] lg:mt-0 lg:max-w-[380px]">
                <svg viewBox="0 0 328 460" class="h-auto w-full" role="img" aria-labelledby="alurJudul" aria-describedby="alurDeskripsi">
                    <title id="alurJudul">Alur sistem monitoring kolam</title>
                    <desc id="alurDeskripsi">Sensor mengirim data ke server, sistem membandingkan dengan ambang batas, peringatan dibuat bila di luar normal, lalu petugas melihat status di dasbor.</desc>

                    {{-- Konten SVG disembunyikan dari pembaca layar (deskripsi sudah ada di <desc>) --}}
                    <g aria-hidden="true">
                    {{-- Penghubung --}}
                    <g class="flow-connector" stroke-linecap="round">
                        <line x1="52" y1="72" x2="52" y2="96" />
                        <line x1="52" y1="156" x2="52" y2="180" />
                        <line x1="52" y1="240" x2="52" y2="264" />
                        <line x1="52" y1="324" x2="52" y2="348" />
                    </g>
                    <g class="flow-arrow">
                        <polygon points="52,103 47,95 57,95" />
                        <polygon points="52,187 47,179 57,179" />
                        <polygon points="52,271 47,263 57,263" />
                        <polygon points="52,355 47,347 57,347" />
                    </g>

                    {{-- Langkah --}}
                    <g>
                        <rect class="flow-node" x="12" y="16" width="304" height="56" rx="12" />
                        <circle class="flow-badge" cx="52" cy="44" r="15" />
                        <text class="flow-number" x="52" y="48" text-anchor="middle">1</text>
                        <text class="flow-step" x="80" y="49">Sensor</text>
                    </g>
                    <g>
                        <rect class="flow-node" x="12" y="100" width="304" height="56" rx="12" />
                        <circle class="flow-badge" cx="52" cy="128" r="15" />
                        <text class="flow-number" x="52" y="132" text-anchor="middle">2</text>
                        <text class="flow-step" x="80" y="133">Server</text>
                    </g>
                    <g>
                        <rect class="flow-node" x="12" y="184" width="304" height="56" rx="12" />
                        <circle class="flow-badge" cx="52" cy="212" r="15" />
                        <text class="flow-number" x="52" y="216" text-anchor="middle">3</text>
                        <text class="flow-step" x="80" y="217">Ambang batas</text>
                    </g>
                    <g>
                        <rect class="flow-node" x="12" y="268" width="304" height="56" rx="12" />
                        <circle class="flow-badge" cx="52" cy="296" r="15" />
                        <text class="flow-number" x="52" y="300" text-anchor="middle">4</text>
                        <text class="flow-step" x="80" y="301">Peringatan</text>
                    </g>
                    <g>
                        <rect class="flow-node-accent" x="12" y="352" width="304" height="56" rx="12" />
                        <circle class="flow-badge" cx="52" cy="380" r="15" />
                        <text class="flow-number" x="52" y="384" text-anchor="middle">5</text>
                        <text class="flow-step" x="80" y="385">Dasbor</text>
                    </g>
                    </g>{{-- /aria-hidden --}}
                </svg>
            </div>
        </section>

        {{-- Yang dipantau --}}
        <section class="border-t border-border bg-surface-alt/40" aria-labelledby="judul-parameter">
            <div class="mx-auto w-full max-w-6xl px-4 py-12 sm:px-6 sm:py-16">
                <h2 id="judul-parameter" class="text-xl font-semibold text-text sm:text-2xl">
                    Yang dipantau
                </h2>
                <p class="mt-2 max-w-prose text-sm text-muted">
                    Enam parameter kualitas air dengan satuan dan nama yang sama seperti pada dasbor dan aplikasi.
                </p>

                @php
                use App\Support\SensorParameter;
                $parameterNotes = [
                    SensorParameter::PH             => 'Menunjukkan tingkat keasaman air yang memengaruhi kenyamanan dan nafsu makan ikan.',
                    SensorParameter::TEMPERATURE    => 'Menjaga suhu air agar metabolisme dan pertumbuhan ikan tetap stabil.',
                    SensorParameter::AMMONIA        => 'Memantau sisa metabolisme yang dapat mengganggu kesehatan ikan bila menumpuk.',
                    SensorParameter::TURBIDITY      => 'Menilai kejernihan air sebagai tanda kandungan partikel dan bahan organik.',
                    SensorParameter::DISSOLVED_OXYGEN => 'Memastikan pasokan oksigen cukup untuk pernapasan ikan dan kerja filter biologis.',
                    SensorParameter::WATER_LEVEL    => 'Mengawasi ketinggian air agar volume kolam dan sirkulasi tetap sesuai.',
                ];
                @endphp

                <ul class="mt-8 grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3" role="list">
                    @foreach(\App\Support\SensorParameter::all() as $parameter)
                        <li class="rounded-2xl border border-border bg-surface p-5">
                            <div class="flex items-start gap-3">
                                <span class="flex h-9 w-9 shrink-0 items-center justify-center rounded-full bg-primary-tint text-primary">
                                    <x-icon :name="\App\Support\SensorParameter::icon($parameter)" size="w-5 h-5" />
                                </span>
                                <div class="min-w-0">
                                    <p class="text-base font-semibold leading-snug text-text">
                                        {{ \App\Support\SensorParameter::label($parameter) }}
                                    </p>
                                    <p class="text-xs font-medium text-muted">
                                        Satuan: {{ \App\Support\SensorParameter::unit($parameter) }}
                                    </p>
                                </div>
                            </div>
                            <p class="mt-3 text-sm leading-relaxed text-muted">
                                {{ $parameterNotes[$parameter] ?? '' }}
                            </p>
                        </li>
                    @endforeach
                </ul>
            </div>
        </section>

        {{-- Cara kerja --}}
        <section id="cara-kerja" class="scroll-mt-20 border-t border-border" aria-labelledby="judul-cara-kerja">
            <div class="mx-auto w-full max-w-6xl px-4 py-12 sm:px-6 sm:py-16">
                <h2 id="judul-cara-kerja" class="text-xl font-semibold text-text sm:text-2xl">
                    Cara kerja
                </h2>
                <p class="mt-2 max-w-prose text-sm text-muted">
                    Empat langkah dari pembacaan sensor sampai status yang terlihat oleh petugas.
                </p>

                <ol class="mt-8 grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4" role="list">
                    @foreach([
                        ['judul' => 'Sensor mengirim data', 'isi' => 'Perangkat di kolam mengirim pembacaan parameter ke server secara berkala.'],
                        ['judul' => 'Dibandingkan dengan ambang batas', 'isi' => 'Setiap nilai diperiksa terhadap ambang batas normal, waspada, dan bahaya yang tersimpan di sistem.'],
                        ['judul' => 'Peringatan dibuat', 'isi' => 'Bila nilai keluar dari rentang normal, sistem membuat peringatan sesuai tingkatannya.'],
                        ['judul' => 'Petugas melihat status', 'isi' => 'Petugas memantau status kolam lewat web dan aplikasi mobile, lengkap dengan riwayat nilainya.'],
                    ] as $index => $langkah)
                        <li class="rounded-2xl border border-border bg-surface p-5">
                            <span class="flex h-8 w-8 items-center justify-center rounded-full bg-primary text-sm font-bold text-primary-contrast">
                                {{ $index + 1 }}
                            </span>
                            <p class="mt-3 text-base font-semibold leading-snug text-text">{{ $langkah['judul'] }}</p>
                            <p class="mt-2 text-sm leading-relaxed text-muted">{{ $langkah['isi'] }}</p>
                        </li>
                    @endforeach
                </ol>
            </div>
        </section>

        {{-- Status yang Anda lihat --}}
        <section class="border-t border-border bg-surface-alt/40" aria-labelledby="judul-status">
            <div class="mx-auto w-full max-w-6xl px-4 py-12 sm:px-6 sm:py-16">
                <h2 id="judul-status" class="text-xl font-semibold text-text sm:text-2xl">
                    Status yang Anda lihat
                </h2>
                <p class="mt-2 max-w-prose text-sm text-muted">
                    Setiap status selalu tampil sebagai warna, ikon, dan kata — bukan warna saja.
                </p>

                <ul class="mt-8 grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3" role="list">
                    <li class="rounded-2xl border border-border bg-surface p-5">
                        <x-status-chip status="normal" />
                        <p class="mt-3 text-sm leading-relaxed text-muted">Semua parameter yang terukur berada di dalam rentang normal.</p>
                    </li>
                    <li class="rounded-2xl border border-border bg-surface p-5">
                        <x-status-chip status="warning" />
                        <p class="mt-3 text-sm leading-relaxed text-muted">Ada parameter di luar rentang normal sehingga perlu perhatian.</p>
                    </li>
                    <li class="rounded-2xl border border-border bg-surface p-5">
                        <x-status-chip status="danger" />
                        <p class="mt-3 text-sm leading-relaxed text-muted">Ada parameter pada batas bahaya dan perlu ditangani segera.</p>
                    </li>
                    <li class="rounded-2xl border border-border bg-surface p-5">
                        <x-status-chip status="offline" />
                        <p class="mt-3 text-sm leading-relaxed text-muted">Perangkat tidak mengirim data melebihi batas waktu yang ditentukan.</p>
                    </li>
                    <li class="rounded-2xl border border-border bg-surface p-5">
                        <x-status-chip status="no_data" />
                        <p class="mt-3 text-sm leading-relaxed text-muted">Kolam belum pernah menerima pembacaan dari perangkat.</p>
                    </li>
                </ul>
            </div>
        </section>

        {{-- Untuk siapa --}}
        <section class="border-t border-border" aria-labelledby="judul-pengguna">
            <div class="mx-auto w-full max-w-6xl px-4 py-12 sm:px-6 sm:py-16">
                <h2 id="judul-pengguna" class="text-xl font-semibold text-text sm:text-2xl">
                    Untuk siapa
                </h2>

                <div class="mt-8 grid grid-cols-1 gap-4 lg:grid-cols-2">
                    <div class="rounded-2xl border border-border bg-surface p-6">
                        <div class="flex items-center gap-3">
                            <span class="flex h-9 w-9 items-center justify-center rounded-full bg-primary-tint text-primary">
                                <x-icon name="fish" size="w-5 h-5" />
                            </span>
                            <h3 class="text-base font-semibold text-text">Petugas Kolam</h3>
                        </div>
                        <p class="mt-3 text-sm leading-relaxed text-muted">
                            Memantau nilai parameter, membaca grafik riwayat, dan mengikuti peringatan lewat web serta aplikasi mobile.
                        </p>
                    </div>

                    <div class="rounded-2xl border border-border bg-surface p-6">
                        <div class="flex items-center gap-3">
                            <span class="flex h-9 w-9 items-center justify-center rounded-full bg-primary-tint text-primary">
                                <x-icon name="settings" size="w-5 h-5" />
                            </span>
                            <h3 class="text-base font-semibold text-text">Admin Sistem</h3>
                        </div>
                        <p class="mt-3 text-sm leading-relaxed text-muted">
                            Mengelola kolam, perangkat, ambang batas, dan pengguna melalui halaman admin di web.
                        </p>
                    </div>
                </div>
            </div>
        </section>

        {{-- Fitur utama (hanya yang sudah tersedia) --}}
        <section class="border-t border-border bg-surface-alt/40" aria-labelledby="judul-fitur">
            <div class="mx-auto w-full max-w-6xl px-4 py-12 sm:px-6 sm:py-16">
                <h2 id="judul-fitur" class="text-xl font-semibold text-text sm:text-2xl">
                    Fitur utama
                </h2>

                <ul class="mt-8 grid grid-cols-1 gap-4 sm:grid-cols-2" role="list">
                    @foreach([
                        ['judul' => 'Dasbor status kolam', 'isi' => 'Ringkasan status seluruh kolam beserta nilai enam parameter pada satu layar.'],
                        ['judul' => 'Grafik riwayat interaktif', 'isi' => 'Menelusuri nilai per parameter pada rentang 24 jam, 7 hari, atau 30 hari.'],
                        ['judul' => 'Notifikasi peringatan', 'isi' => 'Daftar peringatan aktif, lonceng notifikasi di web, dan spanduk peringatan di aplikasi mobile.'],
                        ['judul' => 'Manajemen oleh admin', 'isi' => 'Mengelola kolam, perangkat, ambang batas, dan pengguna melalui halaman admin di web.'],
                    ] as $fitur)
                        <li class="rounded-2xl border border-border bg-surface p-5">
                            <div class="flex items-start gap-3">
                                <x-icon name="check-circle" size="w-5 h-5" class="mt-0.5 text-normal" />
                                <div class="min-w-0">
                                    <p class="text-base font-semibold leading-snug text-text">{{ $fitur['judul'] }}</p>
                                    <p class="mt-1.5 text-sm leading-relaxed text-muted">{{ $fitur['isi'] }}</p>
                                </div>
                            </div>
                        </li>
                    @endforeach
                </ul>
            </div>
        </section>

        {{-- Rencana pengembangan --}}
        <section class="border-t border-border" aria-labelledby="judul-rencana">
            <div class="mx-auto w-full max-w-6xl px-4 py-12 sm:px-6 sm:py-16">
                <div class="flex flex-wrap items-center gap-3">
                    <h2 id="judul-rencana" class="text-xl font-semibold text-text sm:text-2xl">
                        Rencana pengembangan
                    </h2>
                    <span class="inline-flex items-center gap-1.5 rounded-full border border-warning bg-warning-bg px-2.5 py-1 text-xs font-semibold text-warning-on">
                        <x-icon name="clock" size="w-3.5 h-3.5" />
                        Dalam pengembangan
                    </span>
                </div>

                <ul class="mt-6 grid grid-cols-1 gap-4 sm:grid-cols-2" role="list">
                    <li class="rounded-2xl border border-dashed border-border bg-surface p-5">
                        <p class="text-base font-semibold text-text">Kontrol otomatis filtrasi RAS</p>
                        <p class="mt-1.5 text-sm leading-relaxed text-muted">
                            Penyesuaian kerja filtrasi berdasarkan pembacaan sensor. Belum tersedia pada versi ini.
                        </p>
                    </li>
                    <li class="rounded-2xl border border-dashed border-border bg-surface p-5">
                        <p class="text-base font-semibold text-text">Deteksi ikan sakit berbasis kamera</p>
                        <p class="mt-1.5 text-sm leading-relaxed text-muted">
                            Pengenalan kondisi ikan dari tangkapan kamera kolam. Belum tersedia pada versi ini.
                        </p>
                    </li>
                </ul>
            </div>
        </section>
    </main>

    {{-- Pita bawah --}}
    <footer class="border-t border-border bg-surface">
        <div class="mx-auto flex w-full max-w-6xl flex-col gap-3 px-4 py-8 sm:flex-row sm:items-center sm:justify-between sm:px-6">
            <div class="flex items-center gap-2.5">
                <x-logo size="sm" />
                <div>
                    <p class="text-sm font-semibold text-text">AIoT RAS Monitoring Kolam</p>
                    <p class="text-xs text-muted">Kelompok 5 AI OTY &middot; Politeknik Negeri Subang</p>
                </div>
            </div>
            <p class="text-xs text-muted">Proyek akademik</p>
        </div>
    </footer>
</body>
</html>
