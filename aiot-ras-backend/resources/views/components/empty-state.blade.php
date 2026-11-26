@props([
    'title'       => 'Belum Ada Data',
    'description' => 'Belum ada data sensor atau rekaman yang tersedia saat ini.',
    'icon'        => 'activity'
])

<div class="rounded-2xl border border-dashed border-border p-8 text-center bg-surface-alt/40">
    <div class="w-12 h-12 rounded-full bg-surface text-muted border border-border mx-auto flex items-center justify-center mb-3">
        <x-icon :name="$icon" size="w-6 h-6" />
    </div>
    <h4 class="text-sm font-semibold text-text mb-1">
        {{ $title }}
    </h4>
    <p class="text-xs text-muted max-w-sm mx-auto">
        {{ $description }}
    </p>
    {{ $slot }}
</div>
