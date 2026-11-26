@props([
    'size' => 'md', // sm, md, lg
])

@php
// Rasio kotak selalu 3:2 agar logo (1536 x 1024) tidak terdistorsi.
// Logo tidak diubah: latar hitam dibiarkan, object-contain menjaga proporsi.
$box = match ($size) {
    'sm' => 'w-12 h-8',
    'lg' => 'w-36 h-24',
    default => 'w-24 h-16',
};
@endphp

<div {{ $attributes->merge(['class' => "shrink-0 overflow-hidden rounded-xl border border-border bg-surface p-px {$box}"]) }}>
    <img src="{{ asset('images/logo.png') }}"
         alt="Logo AIoT RAS Monitoring Kolam"
         width="1536"
         height="1024"
         decoding="async"
         class="h-full w-full object-contain">
</div>
