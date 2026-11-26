<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="csrf-token" content="{{ csrf_token() }}">

    <title>{{ $title ?? 'Masuk' }} - AIoT RAS</title>

    <meta name="theme-color" content="{{ config('aiot.theme_color') }}">
    <link rel="icon" type="image/png" href="{{ asset('images/logo.png') }}">

    @vite(['resources/css/app.css', 'resources/js/app.js'])

    <script>
        // Init theme immediately to avoid flash of light mode
        try {
            const saved = localStorage.getItem('theme');
            if (saved === 'dark' || (!saved && window.matchMedia('(prefers-color-scheme: dark)').matches)) {
                document.documentElement.classList.add('dark');
                document.documentElement.setAttribute('data-theme', 'dark');
            } else {
                document.documentElement.classList.remove('dark');
                document.documentElement.removeAttribute('data-theme');
            }
        } catch (e) {
            console.error('Local storage unavailable:', e);
        }
    </script>
</head>
<body class="bg-bg text-text min-h-screen flex items-center justify-center p-4">
    <main class="w-full max-w-md mx-auto">
        {{ $slot }}
    </main>
</body>
</html>
