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
import '../../../shared/widgets/role_chip.dart';
import '../../../shared/widgets/skeleton_box.dart';
import '../../../shared/widgets/status_banner.dart';
import '../../../shared/widgets/summary_strip.dart';
import '../../../theme/app_theme.dart';
import '../../admin/providers/admin_summary_providers.dart';
import '../../admin/screens/admin_devices_screen.dart';
import '../../admin/screens/admin_ponds_screen.dart';
import '../../admin/screens/admin_users_screen.dart';
import '../../admin/widgets/admin_summary_panel.dart';
import '../data/pond_model.dart';
import '../pond_providers.dart';
import 'pond_detail_screen.dart';

const double _homeHeroHeight = 160;
const double _homeSummaryOverlap = 24;

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, this.nowUtc, this.onAdminAlertsTap});

  /// Jam UTC opsional untuk snapshot test yang deterministik.
  final DateTime? nowUtc;
  final VoidCallback? onAdminAlertsTap;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with TickerProviderStateMixin {
  Timer? _timer;
  late final AnimationController _entranceController;
  final Map<int, CurvedAnimation> _entranceAnimations = {};
  bool _entranceScheduled = false;
  bool _entranceFinished = false;
  int _entranceSteps = 3;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(vsync: this, value: 0);
    _entranceController.addStatusListener(_handleEntranceStatus);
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
    _entranceController.removeStatusListener(_handleEntranceStatus);
    for (final animation in _entranceAnimations.values) {
      animation.dispose();
    }
    _entranceController.dispose();
    super.dispose();
  }

  void _handleEntranceStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _entranceFinished || !mounted) {
      return;
    }
    _entranceFinished = true;
    _entranceController.removeStatusListener(_handleEntranceStatus);
    setState(() {});
    _scheduleAnimationCleanup();
  }

  void _scheduleAnimationCleanup() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      for (final animation in _entranceAnimations.values) {
        animation.dispose();
      }
      _entranceAnimations.clear();
    });
  }

  Future<void> _refresh() async {
    ref.invalidate(pondListProvider);
    final isAdmin = ref.read(authProvider).user?.role == 'admin';
    if (isAdmin) ref.invalidate(adminSummaryProvider);
    try {
      await ref.read(pondListProvider.future);
    } catch (_) {
      // Provider menampilkan keadaan galat yang ramah; jangan bocorkan detail.
    }
    if (isAdmin) {
      try {
        await ref.read(adminSummaryProvider.future);
      } catch (_) {
        // Galat ringkasan ditampilkan terpisah dari daftar kolam.
      }
    }
  }

  void _scheduleEntrance(int pondCount, bool reduceMotion, {required bool isAdmin}) {
    if (_entranceScheduled) return;
    _entranceScheduled = true;
    final contentSteps = (pondCount == 0 ? 1 : pondCount) + (isAdmin ? 3 : 2);
    _entranceSteps = contentSteps < 3 ? 3 : contentSteps;
    _entranceController.duration = Duration(milliseconds: 300 * _entranceSteps);
    if (reduceMotion) {
      _entranceFinished = true;
      _entranceController.removeStatusListener(_handleEntranceStatus);
      _entranceController.value = 1;
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          !_entranceFinished &&
          !MediaQuery.disableAnimationsOf(context)) {
        _entranceController.forward();
      }
    });
  }

  Widget _staggered({
    required Widget child,
    required int step,
    required bool reduceMotion,
  }) {
    if (!_entranceScheduled ||
        _entranceFinished ||
        reduceMotion ||
        step < 0 ||
        step >= _entranceSteps) {
      return child;
    }
    final start = step / _entranceSteps;
    final end = (step + 1) / _entranceSteps;
    final animation = _entranceAnimations.putIfAbsent(
      step,
      () => CurvedAnimation(
        parent: _entranceController,
        curve: Interval(start, end, curve: Curves.easeOutCubic),
      ),
    );
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.035),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pondsAsync = ref.watch(pondListProvider);
    final user = ref.watch(authProvider).user;
    final isAdmin = user?.role == 'admin';
    final adminSummaryAsync = isAdmin ? ref.watch(adminSummaryProvider) : null;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (pondsAsync.hasValue) {
      _scheduleEntrance(pondsAsync.value!.length, reduceMotion, isAdmin: isAdmin);
    }
    if (reduceMotion && _entranceScheduled && !_entranceFinished) {
      _entranceController.stop();
      _entranceFinished = true;
      _entranceController.removeStatusListener(_handleEntranceStatus);
      _scheduleAnimationCleanup();
    }

    return Scaffold(
      body: SafeArea(
        child: AppPage(
          child: pondsAsync.when(
            data: (ponds) => RefreshIndicator(
              onRefresh: _refresh,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        _staggered(
                          step: 0,
                          reduceMotion: reduceMotion,
                          child: _HomeHero(
                            userName: user?.name,
                            role: user?.role ?? 'petugas',
                            roleLabel: user?.roleLabel ?? 'Petugas',
                            ponds: ponds,
                            nowUtc: widget.nowUtc,
                            onRefresh: _refresh,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(
                            top: _homeHeroHeight - _homeSummaryOverlap,
                          ),
                          child: _staggered(
                            step: 1,
                            reduceMotion: reduceMotion,
                            child: SummaryStrip(
                              summary: StatusSummary.fromLevels(
                                ponds.map((pond) => pond.displayStatus),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isAdmin && adminSummaryAsync != null)
                    SliverToBoxAdapter(
                      child: _staggered(
                        step: 2,
                        reduceMotion: reduceMotion,
                        child: AdminSummaryPanel(
                          key: const Key('admin-summary-panel'),
                          summary: adminSummaryAsync,
                          onRetry: () => ref.invalidate(adminSummaryProvider),
                          onPondsTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const AdminPondsScreen(),
                            ),
                          ),
                          onDevicesTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const AdminDevicesScreen(),
                            ),
                          ),
                          onAlertsTap: widget.onAdminAlertsTap ?? () {},
                          onUsersTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const AdminUsersScreen(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (ponds.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _staggered(
                        step: isAdmin ? 3 : 2,
                        reduceMotion: reduceMotion,
                        child: EmptyState(
                          icon: Icons.water_outlined,
                          title: AppStrings.homeEmpty,
                          description: 'Belum ada kolam untuk ditampilkan. Coba segarkan data atau hubungi admin.',
                          action: FilledButton.tonal(
                            onPressed: () => _refresh(),
                            child: const Text(AppStrings.retry),
                          ),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                      sliver: SliverList.separated(
                        itemCount: ponds.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final pond = ponds[index];
                          return _staggered(
                            step: index + (isAdmin ? 3 : 2),
                            reduceMotion: reduceMotion,
                            child: PondCard(
                              pond: pond,
                              nowUtc: widget.nowUtc,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => PondDetailScreen(pond: pond),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
            loading: () => _HomeSkeleton(animate: !reduceMotion),
            error: (_, _) => Center(child: ErrorState(onRetry: _refresh)),
          ),
        ),
      ),
    );
  }
}

class _HomeHero extends StatelessWidget {
  const _HomeHero({
    this.userName,
    required this.role,
    required this.roleLabel,
    required this.ponds,
    required this.nowUtc,
    required this.onRefresh,
  });

  final String? userName;
  final String role;
  final String roleLabel;
  final List<PondModel> ponds;
  final DateTime? nowUtc;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final theme = Theme.of(context);
    final name = (userName == null || userName!.trim().isEmpty)
        ? AppStrings.greetingFallback
        : userName!.trim();
    final first = name.split(' ').first;

    final latest = _mostRecentReading(ponds);
    final nowWib = nowUtc == null
        ? null
        : DateFormatter.wibFromMillis(
            nowUtc!.millisecondsSinceEpoch.toDouble(),
          );
    final updated = latest == null
        ? 'Belum ada pembaruan data'
        : 'Diperbarui ${DateFormatter.formatTime(latest)} WIB · ${DateFormatter.relative(latest, now: nowUtc)}';

    return Container(
      key: const Key('home-hero'),
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: _homeHeroHeight),
      padding: const EdgeInsets.fromLTRB(20, 16, 14, 12),
      decoration: BoxDecoration(
        color: t.primary,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  '${AppStrings.greetingPrefix}$first',
                  key: const Key('home-greeting'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: t.primaryContrast,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              RoleChip(label: roleLabel, role: role, onPrimary: true),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.schedule_outlined, size: 16, color: t.primaryContrast),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${DateFormatter.todayLine(now: nowWib)} WIB',
                  key: const Key('home-date-line'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: t.primaryContrast.withValues(alpha: 0.9),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Expanded(
                child: Text(
                  updated,
                  key: const Key('home-updated-line'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: t.primaryContrast.withValues(alpha: 0.9),
                  ),
                ),
              ),
              IconButton(
                key: const Key('home-refresh'),
                tooltip: 'Segarkan data',
                onPressed: () async {
                  await onRefresh();
                },
                icon: const Icon(Icons.refresh),
                color: t.primaryContrast,
                constraints: const BoxConstraints.tightFor(
                  width: 48,
                  height: 48,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String? _mostRecentReading(List<PondModel> ponds) {
    DateTime? latest;
    for (final pond in ponds) {
      final raw = pond.latestReading?.recordedAt ?? pond.lastReadingAt;
      if (raw == null) continue;
      final parsed = DateTime.tryParse(raw)?.toUtc();
      if (parsed != null && (latest == null || parsed.isAfter(latest))) {
        latest = parsed;
      }
    }
    return latest?.toIso8601String();
  }
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton({required this.animate});

  final bool animate;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      key: const Key('home-skeleton'),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      children: [
        SkeletonBox(width: 190, height: 42, animate: animate, radius: 20),
        const SizedBox(height: 12),
        SkeletonBox(width: 180, height: 14, animate: animate),
        const SizedBox(height: 16),
        Row(
          children: [
            SkeletonBox(width: 84, height: 84, radius: 12, animate: animate),
            const SizedBox(width: 8),
            SkeletonBox(width: 84, height: 84, radius: 12, animate: animate),
            const SizedBox(width: 8),
            SkeletonBox(width: 84, height: 84, radius: 12, animate: animate),
          ],
        ),
        const SizedBox(height: 16),
        SkeletonPondCard(animate: animate),
        const SizedBox(height: 12),
        SkeletonPondCard(animate: animate),
      ],
    );
  }
}

/// Kartu kolam kaya informasi (DESIGN.md 6.2).
class PondCard extends StatefulWidget {
  const PondCard({
    super.key,
    required this.pond,
    required this.onTap,
    this.nowUtc,
  });

  final PondModel pond;
  final VoidCallback onTap;
  final DateTime? nowUtc;

  @override
  State<PondCard> createState() => _PondCardState();
}

class _PondCardState extends State<PondCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final pond = widget.pond;
    final t = context.tokens;
    final theme = Theme.of(context);
    final status = pond.displayStatus;
    final recordedAt = pond.latestReading?.recordedAt ?? pond.lastReadingAt;
    final offline = status == StatusLevels.offline;
    final noData = status == StatusLevels.noData;
    final updateLine = offline || noData || recordedAt == null
        ? DateFormatter.updateLine(recordedAt, offline: offline || noData)
        : 'Diperbarui ${DateFormatter.formatTime(recordedAt)} · ${DateFormatter.relative(recordedAt, now: widget.nowUtc)}';
    final deviceLabel = noData
        ? AppStrings.noDataYet
        : (pond.deviceOffline ? AppStrings.offline : AppStrings.online);
    final deviceColor = noData
        ? t.muted
        : (pond.deviceOffline ? t.offlineColor : t.normalColor);
    final attention =
        status == StatusLevels.warning || status == StatusLevels.danger;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final aria =
        '${pond.name}, status ${statusLabel(status)}, ${pond.activeAlertsCount} peringatan aktif, $updateLine';

    final textScaler = MediaQuery.textScalerOf(context);
    final tileExtent = (112 * textScaler.scale(1)).clamp(112.0, 160.0);

    return Semantics(
      container: true,
      button: true,
      label: aria,
      child: ExcludeSemantics(
        child: AnimatedScale(
          scale: _pressed && !reduceMotion ? 0.985 : 1,
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 120),
          child: Container(
            key: Key('pond-card-${pond.id}'),
            decoration: BoxDecoration(
              color: t.cardTintFor(status),
              borderRadius: BorderRadius.circular(AppTheme.radiusCard),
              border: Border.all(
                color: attention ? t.baseFor(status) : t.border,
                width: attention ? 1.5 : 1,
              ),
              boxShadow: attention
                  ? [
                      BoxShadow(
                        color: t.baseFor(status).withValues(alpha: 0.12),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            clipBehavior: Clip.antiAlias,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: widget.onTap,
                splashFactory: reduceMotion
                    ? NoSplash.splashFactory
                    : theme.splashFactory,
                onHighlightChanged: (pressed) {
                  if (_pressed != pressed) setState(() => _pressed = pressed);
                },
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
                          if (attention) ...[
                            const SizedBox(height: 8),
                            Container(
                              key: Key('pond-attention-${pond.id}'),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: t.bgFor(status),
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radiusTile,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    status == StatusLevels.danger
                                        ? Icons.dangerous_outlined
                                        : Icons.warning_amber_outlined,
                                    size: 18,
                                    color: t.onFor(status),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      pond.activeAlertsCount > 0
                                          ? '${pond.activeAlertsCount} ${AppStrings.activeAlerts}'
                                          : 'Ada parameter yang perlu perhatian',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: t.onFor(status),
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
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
                              if (!attention) ...[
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
                              ] else
                                const Spacer(),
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
                                    color: attention ? deviceColor : t.muted,
                                    fontWeight: attention
                                        ? FontWeight.w600
                                        : FontWeight.w400,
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
      ),
    );
  }
}
