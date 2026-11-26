<x-layouts.app :title="$title">
    <x-slot:header>
        Manajemen {{ $title }}
    </x-slot:header>

    <div class="bg-surface border border-border rounded-2xl p-10 text-center max-w-xl mx-auto shadow-2xs my-8">
        <div class="w-16 h-16 rounded-2xl bg-primary/10 text-primary flex items-center justify-center mx-auto mb-4 border border-primary/20">
            <x-icon name="settings" size="w-8 h-8" />
        </div>

        <span class="inline-flex items-center px-3 py-1 rounded-full text-xs font-semibold bg-primary/15 text-primary mb-3">
            Tahap 4B
        </span>

        <h2 class="text-xl font-bold text-text mb-2">
            Segera hadir: Pengelolaan {{ $title }}
        </h2>

        <p class="text-xs text-muted leading-relaxed mb-6">
            Fitur CRUD dan konfigurasi lengkap untuk <strong>{{ $title }}</strong> sedang dipersiapkan untuk rilis Tahap 4B. Pemantauan data tetap berjalan normal melalui Dasbor dan Riwayat.
        </p>

        <a href="{{ route('web.dashboard') }}"
           class="inline-flex items-center gap-2 px-4 py-2 rounded-xl text-xs font-semibold text-primary-contrast bg-primary hover:bg-primary/90 transition shadow-2xs">
            <x-icon name="home" size="w-4 h-4" />
            Kembali ke Dasbor
        </a>
    </div>
</x-layouts.app>
