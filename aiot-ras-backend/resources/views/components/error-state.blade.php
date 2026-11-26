@props([
    'title'       => 'Terjadi Kesalahan',
    'description' => 'Tidak dapat memuat data. Silakan coba beberapa saat lagi.',
])

<div class="rounded-2xl border border-danger/30 bg-danger-bg/40 p-6 text-center">
    <div class="w-10 h-10 rounded-full bg-surface text-danger border border-danger/30 mx-auto flex items-center justify-center mb-2">
        <x-icon name="alert-triangle" size="w-5 h-5" />
    </div>
    <h4 class="text-sm font-semibold text-danger-on mb-1">
        {{ $title }}
    </h4>
    <p class="text-xs text-danger-on max-w-sm mx-auto">
        {{ $description }}
    </p>
    {{ $slot }}
</div>
