@props([
    'pond' => null
])

@php
use App\Support\SensorParameter;
use App\Support\TimeDisplay;

$displayStatus = $pond->computed_display_status ?? 'no_data';
$parameterStatuses = $pond->computed_parameter_statuses ?? [];
$deviceOffline = $displayStatus === 'offline';
$noData = $displayStatus === 'no_data';
$activeAlerts = $pond->active_alerts_count ?? 0;
$lastReadingAt = $pond->computed_last_reading_at;
$reading = $pond->latestReading;

$cardClass = match ($displayStatus) {
    'danger' => 'bg-danger-bg/40 border-danger border-l-4 border-l-danger',
    'warning' => 'bg-warning-bg/40 border-warning border-l-4 border-l-warning',
    'offline' => 'bg-offline-bg/40 border-offline border-l-4 border-l-offline',
    default => 'bg-surface border-border',
};

$statusSentence = match ($displayStatus) {
    'danger' => 'Bahaya',
    'warning' => 'Waspada',
    'offline' => 'Offline',
    'no_data' => 'Belum ada data',
    default => 'Normal',
};

$ariaLabel = $pond->name.', status '.$statusSentence.', '.$activeAlerts.' peringatan aktif, '
    .($lastReadingAt ? TimeDisplay::relative($lastReadingAt) : 'belum ada data');
@endphp

<article class="pond-card border rounded-2xl p-4 sm:p-5 shadow-2xs hover:shadow-xs transition flex flex-col justify-between {{ $cardClass }}"
         aria-label="{{ $ariaLabel }}">
    <div>
        <!-- Baris judul: nama kolam & status chip -->
        <div class="flex items-start justify-between gap-3 mb-1.5">
            <div class="min-w-0">
                <a href="{{ route('web.ponds.show', $pond->id) }}"
                   data-pressable
                   class="text-base font-semibold text-text hover:text-primary transition focus:outline-none focus:underline">
                    {{ $pond->name }}
                </a>
                <p class="text-xs text-muted mt-0.5 flex items-center gap-1">
                    <x-icon name="pin" size="w-4 h-4" />
                    <span class="break-words">{{ $pond->location ?: 'Lokasi belum disetel' }}</span>
                </p>
            </div>
            <x-status-chip :status="$displayStatus" size="sm" />
        </div>

        <!-- Baris pembaruan -->
        <p class="text-xs text-muted flex items-center gap-1 mb-3">
            <x-icon name="clock" size="w-4 h-4" />
            <span>
                @if($noData)
                    Belum ada data dari perangkat
                @elseif($deviceOffline)
                    {{ TimeDisplay::lastData($lastReadingAt) }}
                @else
                    {{ TimeDisplay::updated($lastReadingAt) }}
                @endif
            </span>
        </p>

        <!-- Enam ubin parameter: nilai selalu terlihat tanpa membuka detail -->
        <div class="pond-param-grid">
            @foreach(SensorParameter::all() as $parameter)
                @php
                $value = $reading?->{$parameter};
                $level = $value !== null ? ($parameterStatuses[$parameter] ?? null) : null;
                $dimValue = $deviceOffline;
                $formatted = $value !== null ? SensorParameter::formatDisplay($parameter, (float) $value) : null;
                $statusWord = $deviceOffline ? 'Offline' : match ($level) {
                    'danger' => 'Bahaya',
                    'warning' => 'Waspada',
                    default => 'Normal',
                };
                $tileAria = $formatted !== null
                    ? SensorParameter::label($parameter).', '.$formatted.' '.SensorParameter::unit($parameter).', '.$statusWord
                    : SensorParameter::label($parameter).', belum ada data';
                @endphp

                <div class="relative rounded-xl border border-border bg-surface px-2 py-2 min-w-0"
                     role="group"
                     aria-label="{{ $tileAria }}">
                    @if($level !== null && ! $deviceOffline)
                        <span class="absolute top-1.5 right-1.5 inline-flex items-center" aria-hidden="true">
                            @if($level === 'danger')
                                <x-icon name="x-circle" size="w-4 h-4" class="text-danger" />
                            @elseif($level === 'warning')
                                <x-icon name="alert-triangle" size="w-4 h-4" class="text-warning" />
                            @else
                                <span class="w-2 h-2 rounded-full bg-normal"></span>
                            @endif
                        </span>
                    @endif

                    <span class="w-7 h-7 rounded-full bg-primary-tint text-primary flex items-center justify-center"
                          data-parameter-icon="{{ $parameter }}">
                        <x-icon :name="SensorParameter::icon($parameter)" size="w-4 h-4" />
                    </span>

                    <span class="mt-1 block text-xs font-semibold text-muted leading-tight break-words">
                        {{ SensorParameter::shortLabel($parameter) }}
                    </span>

                    @if($value !== null)
                        <span class="mt-0.5 flex flex-wrap items-baseline gap-x-1 min-w-0">
                            <span class="font-tabular text-lg font-bold leading-tight whitespace-nowrap {{ $dimValue ? 'text-muted' : 'text-text' }}">
                                {{ $formatted }}
                            </span>
                            <span class="text-xs font-medium text-muted">{{ SensorParameter::unit($parameter) }}</span>
                        </span>
                    @else
                        <span class="mt-0.5 block text-xs text-muted italic">Belum ada data</span>
                    @endif
                </div>
            @endforeach
        </div>
    </div>

    <!-- Footer: peringatan aktif, status perangkat, tautan detail -->
    <div class="mt-4 pt-3 border-t border-border flex flex-wrap items-center justify-between gap-2 text-xs">
        <span class="inline-flex items-center gap-1 {{ $activeAlerts > 0 ? 'text-danger font-semibold' : 'text-muted' }}">
            <x-icon name="bell" size="w-4 h-4" />
            {{ $activeAlerts }} peringatan
        </span>

        <span class="inline-flex items-center gap-1 {{ $deviceOffline ? 'text-offline-on' : 'text-normal' }}">
            <span class="w-2 h-2 rounded-full {{ $deviceOffline ? 'bg-offline' : 'bg-normal' }}"></span>
            {{ $deviceOffline ? 'Perangkat offline' : 'Perangkat online' }}
        </span>

        <a href="{{ route('web.ponds.show', $pond->id) }}"
           class="inline-flex items-center gap-1 font-semibold text-primary hover:underline transition">
            Lihat Detail &rarr;
        </a>
    </div>
</article>
