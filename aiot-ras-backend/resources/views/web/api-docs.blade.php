<x-layouts.app :title="'Dokumentasi API v1'">
    <x-slot:header>Dokumentasi API v1</x-slot:header>

    <section class="swagger-shell space-y-4" aria-labelledby="api-docs-title">
        <div class="flex flex-wrap items-start justify-between gap-4 rounded-2xl border border-border bg-surface p-4 sm:items-center sm:p-6">
            <div class="min-w-0">
                <p class="text-xs font-medium text-primary">Dokumentasi khusus admin</p>
                <h2 id="api-docs-title" class="mt-1 text-lg font-semibold text-text">Dokumentasi API v1</h2>
                <p class="mt-2 max-w-3xl text-sm leading-relaxed text-muted">
                Jelajahi kontrak API dan contoh permintaan. Gunakan tombol
                <strong>Authorize</strong> untuk bearer token bila diperlukan. Sesi web aktif juga
                digunakan untuk permintaan API dari halaman ini.
                </p>
            </div>
            <a href="{{ route('web.dashboard') }}"
               class="inline-flex min-h-11 shrink-0 items-center justify-center gap-2 rounded-xl border border-border bg-surface-alt px-4 text-sm font-medium text-text transition-colors duration-150 hover:bg-primary-tint focus:outline-none focus-visible:ring-2 focus-visible:ring-primary">
                <x-icon name="home" size="w-4 h-4" />
                Kembali ke dasbor
            </a>
        </div>

        <div id="swagger-ui" class="rounded-2xl border border-border bg-surface p-2 sm:p-4"
             aria-label="Referensi interaktif API v1"></div>
    </section>

    @push('styles')
        <link rel="stylesheet" href="{{ route('web.api-docs.asset', ['asset' => 'swagger-ui.css']) }}">
    @endpush

    @push('scripts')
        <script src="{{ route('web.api-docs.asset', ['asset' => 'swagger-ui-bundle.js']) }}"></script>
        <script src="{{ route('web.api-docs.asset', ['asset' => 'swagger-ui-standalone-preset.js']) }}"></script>
    <script>
        window.addEventListener('load', () => {
            window.apiDocs = SwaggerUIBundle({
                url: @json(route('web.api-docs.spec')),
                dom_id: '#swagger-ui',
                deepLinking: true,
                displayRequestDuration: true,
                withCredentials: true,
                persistAuthorization: false,
                presets: [SwaggerUIBundle.presets.apis, SwaggerUIStandalonePreset],
                plugins: [SwaggerUIBundle.plugins.DownloadUrl],
                layout: 'StandaloneLayout',
            });
        });
    </script>
    @endpush
</x-layouts.app>
