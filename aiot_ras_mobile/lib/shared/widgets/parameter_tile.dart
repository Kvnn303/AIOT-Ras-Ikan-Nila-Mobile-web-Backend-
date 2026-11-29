import 'package:flutter/material.dart';

import '../../core/constants/sensor_constants.dart';
import '../../core/utils/number_formatter.dart';
import '../../core/utils/status_utils.dart';
import '../../features/pond/data/pond_model.dart';
import '../../theme/app_theme.dart';
import 'motion_value.dart';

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
    final effective = offline ? StatusLevels.offline : status;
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
          constraints: const BoxConstraints(minHeight: 84),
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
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
                  const Spacer(),
                  _StatusMark(level: effective, value: value),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                meta.shortLabel,
                maxLines: 1,
                overflow: TextOverflow.visible,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: t.muted,
                  fontWeight: FontWeight.w600,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 2),
              if (valueText != null)
                MotionValue(
                  valueKey: valueText,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.end,
                      spacing: 4,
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
                  ),
                )
              else
                Text(
                  'Belum ada data',
                  key: Key('parameter-tile-empty-${meta.key}'),
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(color: t.muted, fontStyle: FontStyle.italic),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusMark extends StatelessWidget {
  const _StatusMark({required this.level, required this.value});

  final String? level;
  final double? value;

  @override
  Widget build(BuildContext context) {
    if (value == null) return const SizedBox.shrink();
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
      _ => Container(
        key: Key('parameter-tile-dot-$level'),
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: t.normalColor, shape: BoxShape.circle),
      ),
    };
  }
}
