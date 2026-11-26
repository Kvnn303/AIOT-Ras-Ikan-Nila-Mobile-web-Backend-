<x-layouts.app :title="'Dokumentasi API v1'">
    <x-slot:header>Dokumentasi API v1</x-slot:header>

    <section class="space-y-4" aria-labelledby="api-docs-title">
        <div class="rounded-2xl border border-border bg-surface p-4 sm:p-6">
            <h2 id="api-docs-title" class="text-lg font-semibold text-text">Dokumentasi API</h2>
            <p class="mt-2 text-sm text-muted">
                Jelajahi kontrak API dan contoh permintaan. Gunakan tombol
                <strong>Authorize</strong> untuk bearer token bila diperlukan. Sesi web aktif juga
                digunakan untuk permintaan API dari halaman ini.
            </p>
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
