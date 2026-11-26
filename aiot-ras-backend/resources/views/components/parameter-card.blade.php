@props([
    'parameter'   => '',
    'label'       => '',
    'value'       => null,
    'unit'        => '',
    'status'      => 'normal',
    'recordedAt'  => null,
    'series'      => [], // array of points for sparkline [{bucket_start, avg}]
    'normalMin'   => null,
    'normalMax'   => null,
    'dangerMin'   => null,
    'dangerMax'   => null,
    'isOffline'   => false,
])

@php
use App\Support\SensorParameter;
use App\Support\TimeDisplay;

$hasData = ($value !== null);
$hasRange = ($normalMin !== null || $normalMax !== null);

// Teks rentang normal hanya berasal dari tabel thresholds.
$rangeText = null;
if ($normalMin !== null && $normalMax !== null) {
    $rangeText = 'Normal '.SensorParameter::formatNumber($normalMin).' sampai '.SensorParameter::formatNumber($normalMax);
} elseif ($normalMax !== null) {
    $rangeText = 'maks '.SensorParameter::formatNumber($normalMax);
} elseif ($normalMin !== null) {
    $rangeText = 'min '.SensorParameter::formatNumber($normalMin);
}

// Bilah posisi: skala memakai batas danger bila ada, jika tidak batas normal.
$axisMin = $dangerMin ?? $normalMin;
$axisMax = $dangerMax ?? $normalMax;
$positionPercent = null;
$bandStartPercent = null;
$bandWidthPercent = null;

if ($axisMin !== null && $axisMax !== null && $axisMax > $axisMin) {
    if ($hasData && is_numeric($value)) {
        $positionPercent = max(0, min(100, (((float) $value - $axisMin) / ($axisMax - $axisMin)) * 100));
    }

    if ($normalMin !== null && $normalMax !== null) {
        $bandStartPercent = max(0, min(100, (($normalMin - $axisMin) / ($axisMax - $axisMin)) * 100));
        $bandEndPercent = max(0, min(100, (($normalMax - $axisMin) / ($axisMax - $axisMin)) * 100));
        $bandWidthPercent = max(0, $bandEndPercent - $bandStartPercent);
    }
}

$markerClass = match ($status) {
    'danger' => 'bg-danger',
    'warning' => 'bg-warning',
    default => 'bg-normal',
};

// Generate sparkline SVG coordinates
$points = '';
if (!empty($series) && count($series) > 1) {
    $vals = array_map(fn($item) => (float)($item['avg'] ?? 0), $series);
    $min = min($vals);
    $max = max($vals);
    $diff = $max - $min > 0 ? $max - $min : 1;
    $width = 120;
    $height = 36;
    $padding = 4;
    $effectiveHeight = $height - ($padding * 2);

    $coords = [];
    $count = count($vals);
    foreach ($vals as $idx => $v) {
        $x = round(($idx / ($count - 1)) * $width, 1);
        $norm = ($v - $min) / $diff;
        $y = round($height - $padding - ($norm * $effectiveHeight), 1);
        $coords[] = "$x,$y";
    }
    $points = implode(' ', $coords);
}
@endphp

<div class="bg-surface border border-border rounded-2xl p-5 shadow-2xs flex flex-col justify-between">
    <!-- Header: ikon tonal, label parameter, status chip -->
    <div class="flex items-center justify-between gap-2 mb-3">
        <div class="flex items-center gap-2 min-w-0">
            <span class="w-9 h-9 shrink-0 rounded-full bg-primary-tint text-primary flex items-center justify-center"
                  data-parameter-icon="{{ $parameter }}">
                <x-icon :name="SensorParameter::icon($parameter)" size="w-5 h-5" />
            </span>
            <h3 class="text-base font-semibold text-text break-words">
                {{ $label ?: SensorParameter::label($parameter) }}
            </h3>
        </div>

        <x-status-chip :status="$hasData ? $status : 'no_data'" size="sm" />
    </div>

    <!-- Body: nilai besar & satuan -->
    <div class="my-2">
        @if($hasData)
            <div class="flex flex-wrap items-baseline gap-2">
                <span class="font-tabular text-3xl font-bold tracking-tight {{ $isOffline ? 'text-muted' : 'text-text' }}">
                    {{ SensorParameter::formatDisplay($parameter, (float) $value) }}
                </span>
                <span class="text-xs font-medium text-muted">{{ $unit }}</span>
            </div>

            @if($rangeText)
                <p class="mt-1 text-xs text-muted">{{ $rangeText }}{{ $unit ? ' '.$unit : '' }}</p>
            @endif

            @if($positionPercent !== null)
                <div class="mt-3 h-2 w-full rounded-full bg-surface-alt relative"
                     role="img"
                     aria-label="Posisi nilai {{ SensorParameter::formatDisplay($parameter, (float) $value) }} {{ $unit }} terhadap rentang normal">
                    @if($bandStartPercent !== null)
                        <div class="absolute inset-y-0 rounded-full bg-normal-bg"
                             style="left: {{ $bandStartPercent }}%; width: {{ $bandWidthPercent }}%"></div>
                    @endif
                    <div class="absolute -top-1 h-4 w-1.5 rounded-full {{ $markerClass }}"
                         style="left: calc({{ $positionPercent }}% - 3px)"></div>
                </div>
            @endif
        @else
            <div class="text-sm text-muted italic py-2">
                Belum ada data dari perangkat
            </div>
        @endif
    </div>

    <!-- Sparkline & waktu pembaruan -->
    <div class="mt-3 pt-3 border-t border-border flex items-center justify-between gap-2 text-xs text-muted">
        <span class="flex items-center gap-1.5">
            <x-icon name="clock" size="w-3.5 h-3.5" />
            <span>
                @if($recordedAt)
                    {{ $isOffline ? TimeDisplay::lastData($recordedAt) : TimeDisplay::updated($recordedAt) }}
                @else
                    -
                @endif
            </span>
        </span>

        @if(!empty($points))
            <span class="sparkline-wrapper shrink-0" title="Tren 24 jam terakhir">
                <svg width="100" height="32" viewBox="0 0 120 36" class="overflow-visible stroke-chart-line fill-none" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <polyline points="{{ $points }}" />
                </svg>
            </span>
        @endif
    </div>
</div>
