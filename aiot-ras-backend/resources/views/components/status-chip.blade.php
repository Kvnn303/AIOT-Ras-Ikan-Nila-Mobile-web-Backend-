@props([
    'status' => 'normal', // normal, warning, danger, offline
    'size'   => 'md',     // sm, md, lg
])

@php
$normalized = strtolower((string)$status);

$config = match($normalized) {
    'danger' => [
        'label' => 'Bahaya',
        'icon'  => 'x-circle',
        'class' => 'bg-danger-bg text-danger-on border border-danger',
    ],
    'warning' => [
        'label' => 'Waspada',
        'icon'  => 'alert-triangle',
        'class' => 'bg-warning-bg text-warning-on border border-warning',
    ],
    'offline' => [
        'label' => 'Offline',
        'icon'  => 'wifi-off',
        'class' => 'bg-offline-bg text-offline-on border border-offline',
    ],
    'no_data' => [
        'label' => 'Belum ada data',
        'icon'  => 'clock',
        'class' => 'bg-offline-bg text-offline-on border border-offline',
    ],
    default => [
        'label' => 'Normal',
        'icon'  => 'check-circle',
        'class' => 'bg-normal-bg text-normal-on border border-normal',
    ],
};

$sizeClass = match($size) {
    'sm' => 'px-2 py-0.5 text-xs gap-1',
    'lg' => 'px-3 py-1.5 text-sm gap-2',
    default => 'px-2.5 py-1 text-xs font-medium gap-1.5',
};

$iconSize = match($size) {
    'sm' => 'w-3 h-3',
    'lg' => 'w-4 h-4',
    default => 'w-3.5 h-3.5',
};
@endphp

<span class="inline-flex items-center rounded-full font-medium {{ $sizeClass }} {{ $config['class'] }}" role="status" aria-label="Status: {{ $config['label'] }}">
    <x-icon :name="$config['icon']" :size="$iconSize" />
    <span>{{ $config['label'] }}</span>
</span>
