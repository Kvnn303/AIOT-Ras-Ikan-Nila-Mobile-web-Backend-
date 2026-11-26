import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/sensor_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/status_utils.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../shared/widgets/app_page.dart';
import '../../../shared/widgets/parameter_tile.dart';
import '../../../shared/widgets/skeleton_box.dart';
import '../../../shared/widgets/status_banner.dart';
import '../../../shared/widgets/summary_strip.dart';
import '../../../theme/app_theme.dart';
import '../data/pond_model.dart';
import '../pond_providers.dart';
import 'pond_detail_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Segarkan otomatis tiap 30 detik; tidak ada spanduk/notifikasi ganda.
    _timer = Timer.periodic(
      const Duration(seconds: AppConstants.pondListRefreshSeconds),
      (_) {
        if (mounted) ref.invalidate(pondListProvider);
      },
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(pondListProvider);
    await ref.read(pondListProvider.future);
  }

  @override
  Widget build(BuildContext context) {
    final pondsAsync = ref.watch(pondListProvider);
    final user = ref.watch(authProvider).user;

    return Scaffold(
      body: SafeArea(
        child: AppPage(
          child: pondsAsync.when(
            data: (ponds) => RefreshIndicator(
              onRefresh: _refresh,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(child: _Header(userName: user?.name)),
                  if (ponds.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: EmptyState(
                        icon: Icons.water_outlined,
                        title: AppStrings.homeEmpty,
                        description: 'Tambahkan kolam melalui web admin.',
                        action: FilledButton.tonal(
                          onPressed: _refresh,
                          child: const Text(AppStrings.retry),
                        ),
                      ),
                    )
                  else ...[
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: SummaryStrip(
                          summary: StatusSummary.fromLevels(
                            ponds.map((p) => p.displayStatus),
                          ),
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      sliver: SliverList.separated(
                        itemCount: ponds.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final pond = ponds[index];
                          return PondCard(
                            pond: pond,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => PondDetailScreen(pond: pond),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
            loading: () => const _HomeSkeleton(),
            error: (err, _) => Center(
              child: ErrorState(onRetry: _refresh, detail: err.toString()),
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({this.userName});

  final String? userName;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final theme = Theme.of(context);
    final name = (userName == null || userName!.trim().isEmpty)
        ? AppStrings.greetingFallback
        : userName!.trim();
    final first = name.split(' ').first;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${AppStrings.greetingPrefix}$first',
            key: const Key('home-greeting'),
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 2),
          Text(
            DateFormatter.todayLine(),
            key: const Key('home-date-line'),
            style: theme.textTheme.bodySmall?.copyWith(color: t.muted),
          ),
        ],
      ),
    );
  }
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      children: const [
        SkeletonBox(width: 160, height: 24),
        SizedBox(height: 8),
        SkeletonBox(width: 220, height: 12),
        SizedBox(height: 16),
        Row(
          children: [
            SkeletonBox(width: 84, height: 84, radius: 12),
            SizedBox(width: 8),
            SkeletonBox(width: 84, height: 84, radius: 12),
            SizedBox(width: 8),
            SkeletonBox(width: 84, height: 84, radius: 12),
          ],
        ),
        SizedBox(height: 16),
        SkeletonPondCard(),
        SizedBox(height: 12),
        SkeletonPondCard(),
      ],
    );
  }
}

/// Kartu kolam kaya informasi (DESIGN.md 6.2).
class PondCard extends StatelessWidget {
  const PondCard({super.key, required this.pond, required this.onTap});

  final PondModel pond;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final theme = Theme.of(context);
    final status = pond.displayStatus;
    final recordedAt = pond.latestReading?.recordedAt ?? pond.lastReadingAt;
    final offline = status == StatusLevels.offline;
    final noData = status == StatusLevels.noData;
    final updateLine = DateFormatter.updateLine(
      recordedAt,
      offline: offline || noData,
    );
    final deviceLabel = noData
        ? AppStrings.noDataYet
        : (pond.deviceOffline ? AppStrings.offline : AppStrings.online);
    final deviceColor = noData
        ? t.muted
        : (pond.deviceOffline ? t.offlineColor : t.normalColor);

    final aria =
        '${pond.name}, status ${statusLabel(status)}, ${pond.activeAlertsCount} peringatan aktif, $updateLine';

    final textScaler = MediaQuery.textScalerOf(context);
    final tileExtent = (108 * textScaler.scale(1)).clamp(108.0, 160.0);

    return Semantics(
      container: true,
      button: true,
      label: aria,
      child: ExcludeSemantics(
        child: Container(
          key: Key('pond-card-${pond.id}'),
          decoration: BoxDecoration(
            color: t.cardTintFor(status),
            borderRadius: BorderRadius.circular(AppTheme.radiusCard),
            border: Border.all(color: t.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    child: Container(width: 4, color: t.baseFor(status)),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                pond.name,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusChip(level: status, large: true),
                          ],
                        ),
                        if (pond.location.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                Icons.place_outlined,
                                size: 14,
                                color: t.muted,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  pond.location,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: t.muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 4),
                        Text(
                          updateLine,
                          key: Key('pond-update-${pond.id}'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: t.muted,
                          ),
                        ),
                        const SizedBox(height: 10),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          padding: EdgeInsets.zero,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisSpacing: 6,
                                crossAxisSpacing: 6,
                                mainAxisExtent: tileExtent,
                              ),
                          itemCount: SensorConstants.parameters.length,
                          itemBuilder: (context, index) {
                            final meta = SensorConstants.parameters[index];
                            return ParameterTile(
                              meta: meta,
                              latest: pond.parameter(meta.key),
                              offline: offline,
                              muted: noData,
                            );
                          },
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Icon(
                              Icons.notifications_none,
                              size: 16,
                              color: pond.activeAlertsCount > 0
                                  ? t.dangerColor
                                  : t.muted,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                pond.activeAlertsCount > 0
                                    ? '${pond.activeAlertsCount} ${AppStrings.activeAlerts}'
                                    : AppStrings.zeroAlerts,
                                key: Key('pond-alerts-${pond.id}'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: pond.activeAlertsCount > 0
                                      ? t.dangerColor
                                      : t.muted,
                                  fontWeight: pond.activeAlertsCount > 0
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: deviceColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                deviceLabel,
                                key: Key('pond-device-${pond.id}'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: t.muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
