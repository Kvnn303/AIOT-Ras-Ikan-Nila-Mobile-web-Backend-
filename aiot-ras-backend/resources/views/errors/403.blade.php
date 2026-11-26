<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>403 - Akses Ditolak - AIoT RAS</title>
    <meta name="theme-color" content="{{ config('aiot.theme_color') }}">
    <link rel="icon" type="image/png" href="{{ asset('images/logo.png') }}">
    @vite(['resources/css/app.css', 'resources/js/app.js'])

    <script>
        // Terapkan tema tersimpan sebelum halaman digambar agar tidak berkedip.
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
    </script>
</head>
<body class="bg-bg text-text min-h-screen flex items-center justify-center p-4">
    <div class="bg-surface border border-border rounded-2xl shadow-sm p-8 text-center max-w-md w-full">
        <div class="flex justify-center mb-4">
            <x-logo size="md" />
        </div>

        <p class="text-3xl font-extrabold text-text mb-1 font-tabular" aria-hidden="true">
            403
        </p>
        <h1 class="text-base font-bold text-text mb-2 flex items-center justify-center gap-2">
            <x-icon name="alert-triangle" size="w-4 h-4 text-warning" />
            Akses Ditolak
        </h1>
        <p class="text-xs text-muted mb-6">
            Anda tidak memiliki hak akses untuk membuka halaman ini. Halaman ini hanya diperuntukkan bagi Administrator.
        </p>

        <a href="{{ url('/dashboard') }}"
           class="inline-flex items-center gap-2 px-5 py-2.5 rounded-xl text-xs font-semibold text-primary-contrast bg-primary hover:bg-primary/90 transition shadow-2xs">
            <x-icon name="home" size="w-4 h-4" />
            Kembali ke Dasbor
        </a>
    </div>
</body>
</html>
