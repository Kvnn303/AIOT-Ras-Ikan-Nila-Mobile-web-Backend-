<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>403 - Akses ditolak - AIoT RAS</title>
    <meta name="theme-color" content="{{ config('aiot.theme_color') }}">
    <link rel="icon" type="image/png" href="{{ asset('images/logo.png') }}">
    @vite(['resources/css/app.css', 'resources/js/app.js'])

    <script>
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
<body class="flex min-h-screen items-center justify-center bg-bg p-4 text-text antialiased">
    <x-error-page
        code="403"
        title="Akses ditolak"
        description="Anda tidak memiliki hak akses untuk membuka halaman ini. Halaman ini hanya diperuntukkan bagi Administrator."
        :href="url('/dashboard')"
        action-label="Kembali ke dasbor"
    />
</body>
</html>
