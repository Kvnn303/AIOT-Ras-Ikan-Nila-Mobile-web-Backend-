import 'package:flutter/material.dart';

import '../../core/constants/sensor_constants.dart';
import '../../core/utils/number_formatter.dart';
import '../../core/utils/status_utils.dart';
import '../../features/pond/data/pond_model.dart';
import '../../theme/app_theme.dart';
import 'motion_value.dart';

/// Tata ubin dua kolom dengan tinggi tiap baris mengikuti konten tertingginya.
/// DESIGN.md menetapkan 72 px sebagai tinggi minimum, bukan batas isi.
class ParameterTileGrid extends StatelessWidget {
  const ParameterTileGrid({super.key, required this.tiles});

  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var index = 0; index < tiles.length; index += 2) {
      if (rows.isNotEmpty) rows.add(const SizedBox(height: 6));
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: tiles[index]),
              const SizedBox(width: 6),
              if (index + 1 < tiles.length) Expanded(child: tiles[index + 1]),
            ],
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: rows,
    );
  }
}

/// Ubin parameter ringkas (DESIGN.md 6.3): wadah ikon tonal 28, label 12/600,
/// nilai 20/700 + satuan, penanda status di pojok kanan atas.
class ParameterTile extends StatelessWidget {
  const ParameterTile({
    super.key,
    required this.meta,
    required this.latest,
    required this.offline,
    this.muted = false,
  });

  final SensorMeta meta;
  final PondParameterLatest? latest;
  final bool offline;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final status = latest?.value == null ? null : latest?.status;
    final effective = offline
        ? StatusLevels.offline
        : (muted || latest?.value == null ? StatusLevels.noData : status);
    final statusColor = t.baseFor(effective);
    final bg =
        (effective == StatusLevels.warning || effective == StatusLevels.danger)
        ? t.bgFor(effective)
        : t.surface;
    final value = latest?.value;
    final valueText = value == null
        ? null
        : NumberFormatter.trim(value, maxDecimals: meta.decimalPlaces);
    final isDim = muted || offline || value == null;

    final semantic = value == null
        ? '${meta.label}, belum ada data'
        : '${meta.label} $valueText, ${statusLabel(effective)}';

    return Semantics(
      container: true,
      label: semantic,
      child: ExcludeSemantics(
        child: Container(
          key: Key('parameter-tile-${meta.key}'),
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(AppTheme.radiusTile),
            border: Border.all(
              color:
                  effective == StatusLevels.warning ||
                      effective == StatusLevels.danger
                  ? statusColor.withValues(alpha: 0.35)
                  : t.border,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 28,
                height: 28,
                key: Key('parameter-tile-icon-${meta.key}'),
                decoration: BoxDecoration(
                  color:
                      (effective == StatusLevels.warning ||
                          effective == StatusLevels.danger)
                      ? t.bgFor(effective)
                      : t.primaryTint,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  meta.icon,
                  size: 18,
                  color:
                      (effective == StatusLevels.warning ||
                          effective == StatusLevels.danger)
                      ? t.baseFor(effective)
                      : t.primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            meta.shortLabel,
                            maxLines: 1,
                            overflow: TextOverflow.visible,
                            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: t.muted,
                              fontWeight: FontWeight.w600,
                              height: 1.15,
                            ),
                          ),
                        ),
                        _StatusMark(level: effective),
                      ],
                    ),
                    const SizedBox(height: 2),
                    if (valueText != null)
                      MotionValue(
                        valueKey: valueText,
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.end,
                          spacing: 4,
                          runSpacing: 0,
                          children: [
                            Text(
                              valueText,
                              key: Key('parameter-tile-value-${meta.key}'),
                              softWrap: false,
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(
                                    color: isDim ? t.muted : t.text,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                    height: 1.1,
                                  ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 2),
                              child: Text(
                                latest?.unit.isNotEmpty == true
                                    ? latest!.unit
                                    : meta.unit,
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(
                                      color: t.muted,
                                      fontWeight: FontWeight.w500,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Text(
                        'Belum ada data',
                        key: Key('parameter-tile-empty-${meta.key}'),
                        maxLines: 2,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: t.muted,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusMark extends StatelessWidget {
  const _StatusMark({required this.level});

  final String? level;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return switch (level) {
      StatusLevels.warning => Icon(
        Icons.warning_amber_rounded,
        size: 12,
        color: t.warningColor,
      ),
      StatusLevels.danger => Icon(
        Icons.dangerous,
        size: 12,
        color: t.dangerColor,
      ),
      StatusLevels.offline => Icon(
        Icons.wifi_off_outlined,
        size: 12,
        color: t.offlineColor,
      ),
      StatusLevels.normal => Icon(
        Icons.check_circle_outline,
        key: const Key('parameter-tile-dot-normal'),
        size: 12,
        color: t.normalColor,
      ),
      StatusLevels.noData => Icon(
        Icons.schedule_outlined,
        key: const Key('parameter-tile-dot-no_data'),
        size: 12,
        color: t.offlineColor,
      ),
      _ => Container(
        key: Key('parameter-tile-dot-$level'),
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: t.normalColor, shape: BoxShape.circle),
      ),
    };
  }
}
