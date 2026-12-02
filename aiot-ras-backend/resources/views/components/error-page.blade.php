@props([
    'code',
    'title',
    'description',
    'href',
    'actionLabel' => 'Kembali',
])

<main class="w-full max-w-md rounded-2xl border border-border bg-surface p-6 text-center shadow-sm sm:p-8">
    <div class="mb-4 flex justify-center">
        <x-logo size="md" />
    </div>

    <p class="mb-1 font-tabular text-3xl font-semibold text-muted" aria-hidden="true">{{ $code }}</p>
    <h1 class="mb-2 flex items-center justify-center gap-2 text-lg font-semibold text-text">
        <x-icon name="alert-triangle" size="w-5 h-5" class="shrink-0 text-warning" />
        {{ $title }}
    </h1>
    <p class="mb-6 text-sm leading-relaxed text-muted">{{ $description }}</p>

    <a href="{{ $href }}"
       class="inline-flex min-h-11 items-center justify-center gap-2 rounded-xl bg-primary px-5 text-sm font-medium text-primary-contrast transition-colors duration-150 hover:bg-primary/90 focus:outline-none focus-visible:ring-2 focus-visible:ring-primary focus-visible:ring-offset-2">
        <x-icon name="home" size="w-4 h-4" />
        {{ $actionLabel }}
    </a>
</main>
