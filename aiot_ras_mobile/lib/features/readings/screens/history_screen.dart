import 'dart:async';
import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_motion.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/constants/sensor_constants.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/number_formatter.dart';
import '../../../core/utils/status_utils.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../shared/widgets/app_page.dart';
import '../../../shared/widgets/chart_readout_bar.dart';
import '../../../shared/widgets/series_marker.dart';
import '../../../shared/widgets/skeleton_box.dart';
import '../../../shared/widgets/status_banner.dart';
import '../../../theme/app_theme.dart';
import '../../pond/pond_providers.dart';
import '../data/reading_model.dart';
import '../data/threshold_model.dart';
import '../reading_providers.dart';
import '../utils/series_helpers.dart';

enum TimeRange {
  hours24(
    label: AppStrings.range24h,
    bucket: 'hour',
    span: Duration(hours: 24),
  ),
  days7(label: AppStrings.range7d, bucket: 'day', span: Duration(days: 7)),
  days30(label: AppStrings.range30d, bucket: 'day', span: Duration(days: 30));

  const TimeRange({
    required this.label,
    required this.bucket,
    required this.span,
  });

  final String label;
  final String bucket;
  final Duration span;
}

String _historyErrorMessage(Object? error) => error is AppException
    ? error.message
    : 'Tidak dapat memuat data riwayat.';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({
    super.key,
    this.nowProvider,
    this.initialPondId,
    this.initialParameter,
  });

  final DateTime Function()? nowProvider;
  final int? initialPondId;
  final String? initialParameter;

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  int? _selectedPondId;
  String _selectedParam = 'ph';
  TimeRange _selectedRange = TimeRange.hours24;
  int _currentPage = 1;
  bool _showTable = false;

  /// Jendela waktu dihitung sekali per aksi pengguna — bukan di `build`.
  /// Inilah akar grafik yang berputar: `DateTime.now()` di dalam build membuat
  /// kunci provider berubah setiap frame sehingga data terus dimuat ulang.
  late String _fromIso;
  late String _toIso;

  SeriesResponse? _cachedSeries;

  double? _minX;
  double? _maxX;
  SeriesPoint? _selectedPoint;

  final Map<int, Offset> _pointers = {};
  double? _pinchStartDistance;
  double? _pinchStartMin;
  double? _pinchStartMax;
  double _pinchFocal = 0.5;
  double _plotLeft = 44;
  double _plotWidth = 300;
  double _zoomFullMin = 0;
  double _zoomFullMax = 1;

  @override
  void initState() {
    super.initState();
    _selectedPondId = widget.initialPondId;
    if (widget.initialParameter != null &&
        SensorConstants.findByKey(widget.initialParameter!) != null) {
      _selectedParam = widget.initialParameter!;
    }
    _recomputeWindow();
  }

  void _recomputeWindow() {
    final now = (widget.nowProvider?.call() ?? DateTime.now()).toUtc();
    final from = now.subtract(_selectedRange.span);
    // Bulatkan ke menit agar kunci provider tidak berubah tiap detik.
    final rounded = DateTime.utc(
      from.year,
      from.month,
      from.day,
      from.hour,
      from.minute,
    );
    _fromIso = rounded.toIso8601String();
    _toIso = now.toIso8601String();
  }

  void _resetZoom() {
    _minX = null;
    _maxX = null;
    _selectedPoint = null;
  }

  void _changeRange(TimeRange range) {
    if (_selectedRange == range) return;
    unawaited(AppHaptics.selectionClick());
    setState(() {
      _selectedRange = range;
      _currentPage = 1;
      _recomputeWindow();
      _resetZoom();
    });
  }

  void _changeParam(String param) {
    if (_selectedParam == param) return;
    unawaited(AppHaptics.selectionClick());
    setState(() {
      _selectedParam = param;
      _currentPage = 1;
      _resetZoom();
    });
  }

  Future<void> _refresh() async {
    setState(() {
      _recomputeWindow();
      _resetZoom();
    });
    ref.invalidate(pondListProvider);
    ref.invalidate(thresholdsProvider);
    if (_selectedPondId != null) {
      await ref.read(seriesProvider(_paramsFor(_selectedPondId!)).future);
    }
  }

  SeriesParams _paramsFor(int pondId) => SeriesParams(
    pondId: pondId,
    parameter: _selectedParam,
    bucket: _selectedRange.bucket,
    from: _fromIso,
    to: _toIso,
  );

  void _openRangeSheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(title: Text(AppStrings.changeRange)),
            for (final range in TimeRange.values)
              ListTile(
                leading: Icon(
                  range == _selectedRange
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                ),
                title: Text(range.label),
                onTap: () {
                  Navigator.pop(ctx);
                  _changeRange(range);
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pondsAsync = ref.watch(pondListProvider);
    final thresholdsAsync = ref.watch(thresholdsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.historyTitle)),
      body: SafeArea(
        child: AppPage(
          child: pondsAsync.when(
            data: (ponds) {
              if (ponds.isEmpty) {
                return const EmptyState(
                  icon: Icons.water_outlined,
                  title: AppStrings.homeEmpty,
                  description: 'Tambahkan kolam melalui web admin.',
                );
              }

              _selectedPondId ??= ponds.first.id;
              final pondId = _selectedPondId!;
              final params = _paramsFor(pondId);
              final seriesAsync = ref.watch(seriesProvider(params));

              ref.listen(seriesProvider(params), (_, next) {
                next.whenData((data) {
                  if (!mounted) return;
                  setState(() {
                    _cachedSeries = data;
                  });
                });
              });

              final fresh = seriesAsync.value;
              // Tampilkan data lama (meredup) saat rentang/parameter berganti
              // sampai data baru tiba (DESIGN.md 6.8).
              final series = fresh ?? _cachedSeries;
              final dimmed = fresh == null && series != null;
              final thresholds = thresholdsAsync.value ?? const [];
              final threshold = thresholds
                  .where((th) => th.parameter == _selectedParam)
                  .firstOrNull;
              final meta = SensorConstants.findByKey(_selectedParam);
              // Desimal mengikuti aturan backend (SensorParameter::decimals);
              // meta klien hanya cadangan bila ambang belum termuat.
              final decimals = threshold?.decimals ?? meta?.decimalPlaces ?? 2;

              final windowPoints = series == null
                  ? const <SeriesPoint>[]
                  : pointsInWindow(series.data, _minX, _maxX);
              final summary = summarizeSeries(windowPoints);

              final pageParams = ReadingsPageParams(
                pondId: pondId,
                parameter: _selectedParam,
                from: _fromIso,
                to: _toIso,
                page: _currentPage,
              );
              final readingsPageAsync = ref.watch(
                readingsPageProvider(pageParams),
              );

              return RefreshIndicator(
                onRefresh: _refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                  children: [
                    _PondSelector(
                      ponds: ponds
                          .map((p) => (id: p.id, name: p.name))
                          .toList(),
                      selected: pondId,
                      onChanged: (id) {
                        if (id == null) return;
                        setState(() {
                          _selectedPondId = id;
                          _currentPage = 1;
                          _cachedSeries = null;
                          _resetZoom();
                        });
                      },
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final item in SensorConstants.parameters)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(item.shortLabel),
                                selected: item.key == _selectedParam,
                                onSelected: (_) => _changeParam(item.key),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    SegmentedButton<TimeRange>(
                      showSelectedIcon: false,
                      segments: [
                        for (final range in TimeRange.values)
                          ButtonSegment(value: range, label: Text(range.label)),
                      ],
                      selected: {_selectedRange},
                      onSelectionChanged: (set) => _changeRange(set.first),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SegmentedButton<bool>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(
                              value: false,
                              icon: Icon(Icons.show_chart),
                              label: Text(AppStrings.chartView),
                            ),
                            ButtonSegment(
                              value: true,
                              icon: Icon(Icons.table_rows_outlined),
                              label: Text(AppStrings.tableView),
                            ),
                          ],
                          selected: {_showTable},
                          onSelectionChanged: (set) {
                            setState(() => _showTable = set.first);
                          },
                        ),
                        if (!_showTable && _minX != null)
                          TextButton.icon(
                            key: const Key('chart-reset-zoom'),
                            onPressed: () => setState(_resetZoom),
                            icon: const Icon(Icons.zoom_out_map, size: 18),
                            label: const Text(AppStrings.resetZoom),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (series == null && seriesAsync.isLoading)
                      const _ChartSkeleton()
                    else if (seriesAsync.hasError && series == null)
                      ErrorState(
                        onRetry: _refresh,
                        detail: _historyErrorMessage(seriesAsync.error),
                      )
                    else if (_showTable)
                      _SeriesTable(
                        points: windowPoints,
                        meta: meta,
                        decimals: decimals,
                        onEmpty: _openRangeSheet,
                      )
                    else ...[
                      _SummaryCard(
                        summary: summary,
                        unit: meta?.unit ?? '',
                        decimals: decimals,
                      ),
                      const SizedBox(height: 10),
                      ChartReadoutBar(
                        timeLabel: _selectedPoint == null
                            ? null
                            : DateFormatter.formatDateTime(
                                _selectedPoint!.bucketStart,
                              ),
                        valueText: _selectedPoint == null
                            ? null
                            : NumberFormatter.trim(
                                _selectedPoint!.avg,
                                maxDecimals: decimals,
                              ),
                        unit: meta?.unit ?? '',
                        status: _selectedPoint?.status,
                      ),
                      AnimatedOpacity(
                        opacity: dimmed ? 0.45 : 1,
                        duration: AppMotion.duration(context, AppMotion.fast),
                        child: _ChartCard(
                          points: windowPoints,
                          allPoints: series?.data ?? const [],
                          threshold: threshold,
                          meta: meta,
                          decimals: decimals,
                          range: _selectedRange,
                          minX: _minX,
                          maxX: _maxX,
                          selectedPoint: _selectedPoint,
                          onEmpty: _openRangeSheet,
                          onZoomReset: () {
                            setState(_resetZoom);
                          },
                          onPointerDown: _onPointerDown,
                          onPointerUp: _onPointerUp,
                          onPointerMove: _onPointerMove,
                          onPlotMetrics: (left, width) {
                            _plotLeft = left;
                            _plotWidth = width;
                          },
                          onTouch: _onChartTouch,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _ChartLegend(hasOfflineGap: _hasOfflineGap(series?.data)),
                    ],
                    const SizedBox(height: 16),
                    Text(
                      AppStrings.readingsList,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    _ReadingsList(
                      async: readingsPageAsync,
                      parameter: _selectedParam,
                      currentPage: _currentPage,
                      onPage: (page) => setState(() => _currentPage = page),
                      onRetry: () =>
                          ref.invalidate(readingsPageProvider(pageParams)),
                    ),
                  ],
                ),
              );
            },
            loading: () => const _ChartSkeleton(),
            error: (err, _) => Center(
              child: ErrorState(
                onRetry: _refresh,
                detail: _historyErrorMessage(err),
              ),
            ),
          ),
        ),
      ),
    );
  }

  bool _hasOfflineGap(List<SeriesPoint>? points) =>
      points != null && offlineGaps(points).isNotEmpty;

  void _onPointerDown(PointerDownEvent event) {
    _pointers[event.pointer] = event.localPosition;
    if (_pointers.length == 2) _beginPinchMetrics();
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (!_pointers.containsKey(event.pointer)) return;
    _pointers[event.pointer] = event.localPosition;
    if (_pointers.length == 2) _updatePinch();
  }

  void _onPointerUp(PointerEvent event) {
    _pointers.remove(event.pointer);
    if (_pointers.length < 2) _pinchStartDistance = null;
  }

  void _beginPinchMetrics() {
    final points = _pointers.values.toList();
    if (points.length < 2) return;
    final series = _cachedSeries;
    if (series == null || series.data.isEmpty) return;
    _zoomFullMin = seriesX(series.data.first);
    _zoomFullMax = seriesX(series.data.last);
    _pinchStartDistance = (points[0] - points[1]).distance;
    _pinchStartMin = _minX ?? _zoomFullMin;
    _pinchStartMax = _maxX ?? _zoomFullMax;
    final focalPx = ((points[0].dx + points[1].dx) / 2) - _plotLeft;
    _pinchFocal = _plotWidth <= 0
        ? 0.5
        : (focalPx / _plotWidth).clamp(0.0, 1.0);
  }

  void _updatePinch() {
    final startDistance = _pinchStartDistance;
    if (startDistance == null || startDistance <= 0) return;
    final points = _pointers.values.toList();
    if (points.length < 2) return;
    final distance = (points[0] - points[1]).distance;
    if (distance <= 0) return;

    final fullSpan = _zoomFullMax - _zoomFullMin;
    if (fullSpan <= 0) return;
    final startSpan =
        (_pinchStartMax ?? _zoomFullMax) - (_pinchStartMin ?? _zoomFullMin);
    final minSpan = math.max(1000.0, math.min(fullSpan, fullSpan / 8));
    final span = (startSpan * (startDistance / distance))
        .clamp(math.min(minSpan, fullSpan), fullSpan)
        .toDouble();
    final focalX = (_pinchStartMin ?? _zoomFullMin) + _pinchFocal * startSpan;
    var lo = focalX - _pinchFocal * span;
    lo = lo.clamp(_zoomFullMin, _zoomFullMax - span);

    setState(() {
      _minX = lo;
      _maxX = lo + span;
      _selectedPoint = null;
    });
  }

  void _onChartTouch(FlTouchEvent event, LineTouchResponse? response) {
    final spots = response?.lineBarSpots;
    if (spots == null || spots.isEmpty) return;
    final targetX = spots.first.x;
    final series = _cachedSeries;
    if (series == null || series.data.isEmpty) return;

    final nearest = nearestPoint(series.data, targetX);
    if (nearest != null) {
      setState(() => _selectedPoint = nearest);
    }
  }
}

// ── Bagian tampilan ──────────────────────────────────────────────────────────

class _PondSelector extends StatelessWidget {
  const _PondSelector({
    required this.ponds,
    required this.selected,
    required this.onChanged,
  });

  final List<({int id, String name})> ponds;
  final int selected;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: t.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: selected,
          isExpanded: true,
          borderRadius: BorderRadius.circular(AppTheme.radiusTile),
          items: [
            for (final pond in ponds)
              DropdownMenuItem(
                value: pond.id,
                child: Text(
                  pond.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.summary,
    required this.unit,
    required this.decimals,
  });

  final SeriesSummary summary;
  final String unit;
  final int decimals;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final theme = Theme.of(context);

    Widget metric(String label, double? value, {bool big = false}) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(color: t.muted),
        ),
        const SizedBox(height: 2),
        Text(
          NumberFormatter.trim(value, maxDecimals: decimals),
          key: Key('summary-$label'),
          softWrap: true,
          style:
              (big
                      ? theme.textTheme.headlineLarge
                      : theme.textTheme.titleMedium)
                  ?.copyWith(
                    color: t.text,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
        ),
      ],
    );

    return Container(
      key: const Key('series-summary'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: t.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.currentValue,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: t.muted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            NumberFormatter.trim(
                              summary.current,
                              maxDecimals: decimals,
                            ),
                            key: const Key('summary-current'),
                            style: theme.textTheme.headlineLarge?.copyWith(
                              color: t.text,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(width: 4),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              unit,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: t.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(flex: 4, child: metric(AppStrings.minimum, summary.min)),
              Expanded(
                flex: 4,
                child: metric(AppStrings.average, summary.average),
              ),
              Expanded(flex: 4, child: metric(AppStrings.maximum, summary.max)),
            ],
          ),
          if (summary.currentStatus != null) ...[
            const SizedBox(height: 8),
            StatusChip(level: summary.currentStatus),
          ],
        ],
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.points,
    required this.allPoints,
    required this.threshold,
    required this.meta,
    required this.decimals,
    required this.range,
    required this.minX,
    required this.maxX,
    required this.selectedPoint,
    required this.onEmpty,
    required this.onZoomReset,
    required this.onPointerDown,
    required this.onPointerUp,
    required this.onPointerMove,
    required this.onPlotMetrics,
    required this.onTouch,
  });

  final List<SeriesPoint> points;
  final List<SeriesPoint> allPoints;
  final ThresholdModel? threshold;
  final SensorMeta? meta;
  final int decimals;
  final TimeRange range;
  final double? minX;
  final double? maxX;
  final SeriesPoint? selectedPoint;
  final VoidCallback onEmpty;
  final VoidCallback onZoomReset;
  final ValueChanged<PointerDownEvent> onPointerDown;
  final ValueChanged<PointerEvent> onPointerUp;
  final ValueChanged<PointerMoveEvent> onPointerMove;
  final void Function(double left, double width) onPlotMetrics;
  final void Function(FlTouchEvent, LineTouchResponse?) onTouch;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return Container(
        key: const Key('chart-empty'),
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: context.tokens.surface,
          borderRadius: BorderRadius.circular(AppTheme.radiusCard),
          border: Border.all(color: context.tokens.border),
        ),
        child: EmptyState(
          icon: Icons.show_chart,
          title: AppStrings.noSeriesInRange,
          description: 'Pilih rentang waktu lain untuk melihat data.',
          action: OutlinedButton(
            onPressed: onEmpty,
            child: const Text(AppStrings.changeRange),
          ),
        ),
      );
    }

    if (points.length == 1) {
      return _SinglePointCard(
        point: points.first,
        meta: meta,
        decimals: decimals,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        const reservedLeft = 44.0;
        onPlotMetrics(reservedLeft, constraints.maxWidth - reservedLeft);
        return Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: onPointerDown,
          onPointerMove: onPointerMove,
          onPointerUp: onPointerUp,
          onPointerCancel: onPointerUp,
          child: SizedBox(height: 260, child: _buildChart(context)),
        );
      },
    );
  }

  Widget _buildChart(BuildContext context) {
    final t = context.tokens;
    final theme = Theme.of(context);
    final firstX = seriesX(points.first);
    final lastX = seriesX(points.last);
    final viewMin = minX ?? firstX;
    final viewMax = maxX ?? lastX;
    final span = math.max(1.0, viewMax - viewMin);
    final axisTicks = axisLabelTicks(viewMin, viewMax);

    final normalMin = threshold?.normalMin;
    final normalMax = threshold?.normalMax;
    final dangerMin = threshold?.dangerMin;
    final dangerMax = threshold?.dangerMax;

    var lo = points.map((p) => p.avg).reduce(math.min);
    var hi = points.map((p) => p.avg).reduce(math.max);
    for (final value in [normalMin, normalMax, dangerMin, dangerMax]) {
      if (value != null) {
        lo = math.min(lo, value);
        hi = math.max(hi, value);
      }
    }
    if (hi - lo < 0.001) {
      lo -= 0.5;
      hi += 0.5;
    }
    final pad = (hi - lo) * 0.12;
    final yInterval = niceInterval((hi - lo + pad * 2) / 4);
    final minY = ((lo - pad) / yInterval).floorToDouble() * yInterval;
    final maxY = ((hi + pad) / yInterval).ceilToDouble() * yInterval;

    final selectedX = selectedPoint == null ? null : seriesX(selectedPoint!);
    final currentX = lastX;

    final segments = seriesSegments(points);

    return LineChart(
      LineChartData(
        minX: viewMin,
        maxX: viewMax,
        minY: minY,
        maxY: maxY,
        clipData: const FlClipData.all(),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: yInterval,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: t.border, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        rangeAnnotations: RangeAnnotations(
          horizontalRangeAnnotations: [
            if (normalMin != null || normalMax != null)
              HorizontalRangeAnnotation(
                y1: normalMin ?? minY,
                y2: normalMax ?? maxY,
                color: t.normalColor.withValues(alpha: 0.12),
              ),
          ],
          verticalRangeAnnotations: [
            for (final gap in offlineGaps(allPoints))
              VerticalRangeAnnotation(
                x1: gap.from,
                x2: gap.to,
                color: t.offlineContainer,
              ),
          ],
        ),
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            if (normalMin != null)
              HorizontalLine(
                y: normalMin,
                color: t.warningColor,
                strokeWidth: 1,
                dashArray: [6, 4],
                label: HorizontalLineLabel(
                  show: true,
                  alignment: Alignment.topRight,
                  padding: const EdgeInsets.only(right: 4),
                  style: TextStyle(color: t.warningColor, fontSize: 12),
                  labelResolver: (_) => AppStrings.groupWarning,
                ),
              ),
            if (normalMax != null)
              HorizontalLine(
                y: normalMax,
                color: t.warningColor,
                strokeWidth: 1,
                dashArray: [6, 4],
                label: HorizontalLineLabel(
                  show: true,
                  alignment: Alignment.bottomRight,
                  padding: const EdgeInsets.only(right: 4),
                  style: TextStyle(color: t.warningColor, fontSize: 12),
                  labelResolver: (_) => AppStrings.groupWarning,
                ),
              ),
            if (dangerMin != null)
              HorizontalLine(
                y: dangerMin,
                color: t.dangerColor,
                strokeWidth: 1,
                dashArray: [6, 4],
                label: HorizontalLineLabel(
                  show: true,
                  alignment: Alignment.topRight,
                  padding: const EdgeInsets.only(right: 4),
                  style: TextStyle(color: t.dangerColor, fontSize: 12),
                  labelResolver: (_) => AppStrings.groupDanger,
                ),
              ),
            if (dangerMax != null)
              HorizontalLine(
                y: dangerMax,
                color: t.dangerColor,
                strokeWidth: 1,
                dashArray: [6, 4],
                label: HorizontalLineLabel(
                  show: true,
                  alignment: Alignment.bottomRight,
                  padding: const EdgeInsets.only(right: 4),
                  style: TextStyle(color: t.dangerColor, fontSize: 12),
                  labelResolver: (_) => AppStrings.groupDanger,
                ),
              ),
          ],
          verticalLines: [
            if (selectedX != null)
              VerticalLine(
                x: selectedX,
                color: t.muted.withValues(alpha: 0.6),
                strokeWidth: 1,
                dashArray: [4, 4],
              ),
          ],
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            axisNameWidget: meta == null || meta!.unit.isEmpty
                ? null
                : Text(
                    meta!.unit,
                    style: theme.textTheme.labelSmall?.copyWith(color: t.muted),
                  ),
            axisNameSize: 16,
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 44,
              interval: yInterval,
              getTitlesWidget: (value, _) => Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Text(
                  NumberFormatter.trim(value, maxDecimals: decimals),
                  textAlign: TextAlign.right,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: t.muted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: span / 6,
              getTitlesWidget: (value, _) {
                if (!axisTicks.contains(value)) {
                  return const SizedBox.shrink();
                }
                final label = switch (range) {
                  TimeRange.hours24 => DateFormatter.axisTime(value),
                  TimeRange.days7 => DateFormatter.axisWeekdayDay(value),
                  TimeRange.days30 => DateFormatter.axisDayMonth(value),
                };
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    label,
                    style: theme.textTheme.labelSmall?.copyWith(color: t.muted),
                  ),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          handleBuiltInTouches: false,
          // Geser di mana saja pada grafik memilih titik terdekat (scrub),
          // jadi ambang jarak bawaan (10 px) tidak dipakai.
          touchSpotThreshold: double.infinity,
          touchCallback: onTouch,
        ),
        lineBarsData: [
          for (final segment in segments)
            LineChartBarData(
              spots: [
                for (final point in segment) FlSpot(seriesX(point), point.avg),
              ],
              isCurved: segment.length > 2,
              curveSmoothness: 0.2,
              preventCurveOverShooting: true,
              color: t.chartLine,
              barWidth: 2,
              isStrokeCapRound: true,
              dotData: FlDotData(
                show: true,
                getDotPainter: (spot, percent, bar, index) {
                  final point = _pointAtX(spot.x);
                  final isCurrent = (spot.x - currentX).abs() < 1;
                  final shape = markerShapeForStatus(point?.status);
                  if (shape != SeriesMarkerShape.circle) {
                    return SeriesDotPainter(
                      shape: shape,
                      color: t.baseFor(point?.status),
                      ring: t.surface,
                    );
                  }
                  if (isCurrent) {
                    return SeriesDotPainter(
                      shape: markerShapeForStatus(StatusLevels.normal),
                      color: t.chartLine,
                      ring: t.surface,
                      radius: 4,
                    );
                  }
                  return FlDotCirclePainter(
                    radius: 0,
                    color: Colors.transparent,
                    strokeWidth: 0,
                  );
                },
              ),
              belowBarData: BarAreaData(
                show: segment.length > 1,
                color: t.chartLine.withValues(alpha: 0.08),
              ),
            ),
        ],
      ),
      duration: AppMotion.duration(context, AppMotion.fast),
    );
  }

  SeriesPoint? _pointAtX(double x) {
    for (final point in allPoints) {
      if ((seriesX(point) - x).abs() < 1) return point;
    }
    return null;
  }
}

class _SinglePointCard extends StatelessWidget {
  const _SinglePointCard({
    required this.point,
    required this.meta,
    required this.decimals,
  });

  final SeriesPoint point;
  final SensorMeta? meta;
  final int decimals;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final theme = Theme.of(context);
    return Container(
      key: const Key('chart-single-point'),
      height: 200,
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: t.border),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: t.chartLine,
                shape: BoxShape.circle,
                border: Border.all(color: t.surface, width: 3),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '${NumberFormatter.trim(point.avg, maxDecimals: decimals)} ${meta?.unit ?? ''}',
              key: const Key('chart-single-value'),
              style: theme.textTheme.headlineMedium?.copyWith(
                color: t.text,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              DateFormatter.formatDateTime(point.bucketStart),
              style: theme.textTheme.bodySmall?.copyWith(color: t.muted),
            ),
            const SizedBox(height: 8),
            StatusChip(level: point.status),
          ],
        ),
      ),
    );
  }
}

class _SeriesTable extends StatelessWidget {
  const _SeriesTable({
    required this.points,
    required this.meta,
    required this.decimals,
    required this.onEmpty,
  });

  final List<SeriesPoint> points;
  final SensorMeta? meta;
  final int decimals;
  final VoidCallback onEmpty;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final theme = Theme.of(context);

    if (points.isEmpty) {
      return EmptyState(
        icon: Icons.table_rows_outlined,
        title: AppStrings.chartTableEmpty,
        description: 'Pilih rentang waktu lain untuk melihat data.',
        action: OutlinedButton(
          onPressed: onEmpty,
          child: const Text(AppStrings.changeRange),
        ),
      );
    }

    return Container(
      key: const Key('series-table'),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: t.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < points.length; i++) ...[
            if (i > 0) Divider(height: 1, color: t.border),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      DateFormatter.formatDateTime(points[i].bucketStart),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: t.muted,
                      ),
                    ),
                  ),
                  Text(
                    '${NumberFormatter.trim(points[i].avg, maxDecimals: decimals)} ${meta?.unit ?? ''}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusChip(level: points[i].status),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReadingsList extends StatelessWidget {
  const _ReadingsList({
    required this.async,
    required this.parameter,
    required this.currentPage,
    required this.onPage,
    required this.onRetry,
  });

  final AsyncValue<
    ({List<SensorReadingModel> data, int lastPage, int currentPage})
  >
  async;
  final String parameter;
  final int currentPage;
  final ValueChanged<int> onPage;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final theme = Theme.of(context);
    final meta = SensorConstants.findByKey(parameter);

    return async.when(
      data: (page) {
        if (page.data.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: Text(
                AppStrings.noReadingsData,
                style: theme.textTheme.bodyMedium?.copyWith(color: t.muted),
              ),
            ),
          );
        }
        return Column(
          children: [
            Container(
              decoration: BoxDecoration(
                color: t.surface,
                borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                border: Border.all(color: t.border),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < page.data.length; i++) ...[
                    if (i > 0) Divider(height: 1, color: t.border),
                    ListTile(
                      dense: true,
                      title: Text(
                        DateFormatter.formatDateTime(page.data[i].recordedAt),
                        style: theme.textTheme.bodyMedium,
                      ),
                      trailing: Text(
                        page.data[i].valueFor(parameter) == null
                            ? '—'
                            : '${NumberFormatter.trim(page.data[i].valueFor(parameter), maxDecimals: meta?.decimalPlaces ?? 2)} ${meta?.unit ?? ''}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.chevron_left),
                  label: const Text(AppStrings.prevPage),
                  onPressed: currentPage > 1
                      ? () => onPage(currentPage - 1)
                      : null,
                ),
                Text(
                  '${AppStrings.page} $currentPage / ${page.lastPage}',
                  style: theme.textTheme.bodySmall,
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.chevron_right),
                  label: const Text(AppStrings.nextPage),
                  onPressed: currentPage < page.lastPage
                      ? () => onPage(currentPage + 1)
                      : null,
                ),
              ],
            ),
          ],
        );
      },
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (err, _) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: ErrorState(
          onRetry: onRetry,
          detail: _historyErrorMessage(err),
        ),
      ),
    );
  }
}

class _ChartLegend extends StatelessWidget {
  const _ChartLegend({required this.hasOfflineGap});

  final bool hasOfflineGap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final theme = Theme.of(context);

    Widget item(IconData icon, Color color, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(color: t.muted),
        ),
      ],
    );

    // Bentuk diambil dari `markerShapeForStatus`, sumber yang sama dengan
    // penanda titik pada grafik (DESIGN.md 6.7 butir 5).
    Widget markerItem(
      String key,
      SeriesMarkerShape shape,
      Color color,
      String label,
    ) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SeriesMarker(
          key: Key('legend-marker-$key'),
          shape: shape,
          color: color,
          ring: t.surface,
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(color: t.muted),
        ),
      ],
    );

    return Wrap(
      spacing: 12,
      runSpacing: 4,
      children: [
        item(Icons.remove, t.chartLine, 'Garis data'),
        markerItem(
          'normal',
          markerShapeForStatus(StatusLevels.normal),
          t.normalColor,
          'Normal',
        ),
        markerItem(
          'warning',
          markerShapeForStatus(StatusLevels.warning),
          t.warningColor,
          AppStrings.groupWarning,
        ),
        markerItem(
          'danger',
          markerShapeForStatus(StatusLevels.danger),
          t.dangerColor,
          AppStrings.groupDanger,
        ),
        if (hasOfflineGap)
          item(Icons.wifi_off_outlined, t.offlineColor, AppStrings.offlineBand),
      ],
    );
  }
}

class _ChartSkeleton extends StatelessWidget {
  const _ChartSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SkeletonBox(height: 56, radius: 16),
          SizedBox(height: 12),
          Row(
            children: [
              SkeletonBox(width: 72, height: 34, radius: 999),
              SizedBox(width: 8),
              SkeletonBox(width: 72, height: 34, radius: 999),
              SizedBox(width: 8),
              SkeletonBox(width: 72, height: 34, radius: 999),
            ],
          ),
          SizedBox(height: 12),
          SkeletonBox(height: 96, radius: 16),
          SizedBox(height: 12),
          SkeletonBox(height: 260, radius: 16),
        ],
      ),
    );
  }
}
