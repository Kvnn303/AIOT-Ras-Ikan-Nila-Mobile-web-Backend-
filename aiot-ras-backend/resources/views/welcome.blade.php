<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">

    <title>AIoT RAS - Pemantauan Kualitas Air Kolam Nila</title>
    <meta name="description" content="Sistem pemantauan kolam terpal ikan nila dengan sistem resirkulasi air (RAS) berbasis AIoT: pH, suhu, amonia, kekeruhan, oksigen terlarut, dan level air.">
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
                    <span class="block whitespace-nowrap text-xs leading-tight text-muted">Pemantauan kolam</span>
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
        <section class="welcome-hero relative isolate mx-auto grid w-full max-w-6xl grid-cols-1 gap-8 overflow-hidden rounded-b-[2rem] px-4 pb-12 pt-10 sm:px-6 sm:pb-16 sm:pt-14 lg:grid-cols-2 lg:items-center lg:gap-12">
            <div class="welcome-water" aria-hidden="true"></div>
            <div>
                <div class="mb-5 flex items-center gap-3">
                    <x-logo size="md" />
                    <div>
                        <p class="text-sm font-semibold text-text">AIoT RAS</p>
                        <p class="text-xs text-muted">Pemantauan kolam nila</p>
                    </div>
                </div>
                <p class="text-sm font-medium text-primary">
                    Sistem pemantauan kolam terpal
                </p>
                <h1 class="mt-3 max-w-xl text-3xl font-semibold leading-tight text-text sm:text-4xl">
                    Pantau kualitas air kolam nila secara langsung
                </h1>
                <p class="mt-4 max-w-prose text-sm leading-relaxed text-muted">
                    Sistem pemantauan kolam terpal ikan nila dengan sistem resirkulasi air (RAS) berbasis AIoT
                    yang menampilkan kondisi air terkini beserta peringatan ketika nilainya keluar dari rentang normal.
                </p>

                <div class="mt-6 flex flex-wrap items-center gap-3">
                    <a href="{{ route('login') }}"
                       class="inline-flex min-h-11 items-center justify-center rounded-xl bg-primary px-5 text-sm font-semibold text-primary-contrast transition-colors duration-150 hover:bg-primary/90 focus:outline-none focus-visible:ring-2 focus-visible:ring-primary focus-visible:ring-offset-2">
                        Masuk
                    </a>
                    <a href="#cara-kerja"
                       class="inline-flex min-h-11 items-center justify-center gap-2 rounded-xl border border-border bg-surface px-5 text-sm font-medium text-text transition-colors duration-150 hover:bg-surface-alt focus:outline-none focus-visible:ring-2 focus-visible:ring-primary">
                        Lihat cara kerja
                        <x-icon name="chevron-down" size="w-4 h-4" class="text-muted" />
                    </a>
                </div>

                <p class="mt-4 text-xs text-muted">
                    Halaman ini hanya menjelaskan sistem. Data kolam hanya dapat dilihat setelah masuk.
                </p>
            </div>

            {{-- Pratinjau memakai label parameter dan chip status yang sama dengan aplikasi. --}}
            <div class="welcome-preview relative mx-auto mt-2 w-full max-w-xl rounded-2xl border border-border bg-surface p-4 shadow-sm sm:p-5 lg:mt-0" aria-label="Ringkasan pemantauan kolam">
                <div class="flex flex-wrap items-start justify-between gap-3 border-b border-border pb-4">
                    <div>
                        <p class="text-sm font-semibold text-text">Ringkasan pemantauan</p>
                        <p class="mt-1 text-xs text-muted">Enam parameter kualitas air</p>
                    </div>
                    <x-icon name="activity" size="w-5 h-5" class="text-primary" />
                </div>

                <ul class="mt-4 grid grid-cols-2 gap-2 sm:grid-cols-3" role="list" aria-label="Parameter yang dipantau">
                    @foreach(\App\Support\SensorParameter::all() as $parameter)
                        <li data-testid="welcome-parameter-{{ $parameter }}" class="min-w-0 rounded-xl border border-border bg-surface-alt/50 p-3">
                            <div class="flex min-w-0 items-center gap-2">
                                <x-icon :name="\App\Support\SensorParameter::icon($parameter)" size="w-4 h-4" class="shrink-0 text-muted" />
                                <span class="min-w-0 text-xs font-medium text-text">{{ \App\Support\SensorParameter::label($parameter) }}</span>
                            </div>
                            <p class="mt-1 pl-6 text-xs text-muted">{{ \App\Support\SensorParameter::unit($parameter) }}</p>
                        </li>
                    @endforeach
                </ul>

                <div class="mt-4 flex flex-wrap items-center gap-2" aria-label="Kategori status kolam">
                    @foreach(['normal', 'warning', 'danger', 'offline', 'no_data'] as $status)
                        <span data-testid="welcome-status-{{ $status }}">
                            <x-status-chip :status="$status" />
                        </span>
                    @endforeach
                </div>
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

        {{-- Model 3D contoh --}}
        <x-ras-model />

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

        {{-- Lokasi publik (opsional, dari konfigurasi) --}}
        @php
            $location = config('site.location', []);
            $locationName = trim((string) ($location['name'] ?? ''));
            $locationLat = $location['lat'] ?? null;
            $locationLon = $location['lon'] ?? null;
            $hasCoordinates = is_numeric($locationLat) && is_numeric($locationLon);
        @endphp

        @if($locationName !== '')
            <section class="border-t border-border bg-surface-alt/40" aria-labelledby="judul-lokasi">
                <div class="mx-auto w-full max-w-6xl px-4 py-12 sm:px-6 sm:py-16">
                    <h2 id="judul-lokasi" class="text-xl font-semibold text-text sm:text-2xl">
                        Lokasi
                    </h2>
                    <div class="mt-4 flex items-start gap-3 rounded-2xl border border-border bg-surface p-5">
                        <span class="flex h-9 w-9 shrink-0 items-center justify-center rounded-full bg-primary-tint text-primary">
                            <x-icon name="pin" size="w-5 h-5" />
                        </span>
                        <div class="min-w-0">
                            <p class="text-base font-semibold text-text">{{ $locationName }}</p>
                            @if($hasCoordinates)
                                <p class="mt-1 text-sm text-muted">
                                    {{ number_format((float) $locationLat, 5, '.', '') }},
                                    {{ number_format((float) $locationLon, 5, '.', '') }}
                                </p>
                                <a href="https://www.openstreetmap.org/?mlat={{ rawurlencode((string) $locationLat) }}&amp;mlon={{ rawurlencode((string) $locationLon) }}#map=16/{{ rawurlencode((string) $locationLat) }}/{{ rawurlencode((string) $locationLon) }}"
                                   class="mt-2 inline-flex min-h-11 items-center gap-1.5 text-sm font-semibold text-primary underline-offset-4 hover:underline"
                                   target="_blank"
                                   rel="noopener noreferrer">
                                    Lihat di OpenStreetMap
                                    <span class="sr-only">(terbuka di tab baru)</span>
                                </a>
                            @endif
                        </div>
                    </div>
                </div>
            </section>
        @endif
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
