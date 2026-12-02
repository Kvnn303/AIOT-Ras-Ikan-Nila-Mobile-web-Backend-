import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_motion.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/sensor_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/status_utils.dart';
import '../../../core/widgets/animated_status_chip.dart';
import '../../../core/widgets/live_pulse_dot.dart';
import '../../../core/widgets/pressable_scale.dart';
import '../../../shared/widgets/app_page.dart';
import '../../../shared/widgets/parameter_tile.dart';
import '../../../shared/widgets/pond_health_summary_card.dart';
import '../../../shared/widgets/role_chip.dart';
import '../../../shared/widgets/skeleton_box.dart';
import '../../../shared/widgets/status_banner.dart';
import '../../../shared/widgets/summary_strip.dart';
import '../../../theme/app_theme.dart';
import '../../alerts/alert_providers.dart';
import '../../admin/providers/admin_summary_providers.dart';
import '../../admin/screens/admin_devices_screen.dart';
import '../../admin/screens/admin_ponds_screen.dart';
import '../../admin/screens/admin_users_screen.dart';
import '../../admin/widgets/admin_summary_panel.dart';
import '../data/pond_model.dart';
import '../pond_providers.dart';
import 'pond_detail_screen.dart';

double _homeHeroExtent(
  BuildContext context, {
  required String? userName,
  required String roleLabel,
  required List<PondModel> ponds,
  required DateTime? nowUtc,
}) {
  final theme = Theme.of(context);
  final scaler = MediaQuery.textScalerOf(context);
  final contentWidth = math.min(
    MediaQuery.sizeOf(context).width,
    AppTheme.maxContentWidth,
  ) - appPageHorizontalPadding * 2;
  final safeWidth = contentWidth.clamp(1.0, double.infinity).toDouble();
  double textHeight(String text, TextStyle? style, double width) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: scaler,
    )..layout(maxWidth: width.clamp(1.0, safeWidth).toDouble());
    return painter.height;
  }

  final name = userName?.trim().isNotEmpty == true
      ? userName!.trim().split(' ').first
      : AppStrings.greetingFallback;
  final greeting = '${AppStrings.greetingPrefix}$name';
  final greetingHeight = math.max(
    48.0,
    textHeight(greeting, theme.textTheme.headlineSmall, safeWidth - 104),
  );
  final roleHeight = math.max(
    32.0,
    textHeight(roleLabel, theme.textTheme.labelMedium, safeWidth - 32) + 12,
  );
  final wibNow = nowUtc == null
      ? null
      : DateFormatter.wibFromMillis(nowUtc.millisecondsSinceEpoch.toDouble());
  final dateHeight = math.max(
    16.0,
    textHeight(
      '${DateFormatter.todayLine(now: wibNow)} WIB',
      theme.textTheme.bodySmall,
      safeWidth - 22,
    ),
  );
  final latest = _mostRecentReading(ponds);
  final updateLine = latest == null
      ? 'Belum ada pembaruan data'
      : 'Diperbarui ${DateFormatter.formatTime(latest)} WIB · ${DateFormatter.relative(latest, now: nowUtc)}';
  final updateHeight = textHeight(updateLine, theme.textTheme.bodySmall, safeWidth);
  return (8 +
          greetingHeight +
          4 +
          4 +
          roleHeight +
          4 +
          dateHeight +
          2 +
          updateHeight +
          8)
      .ceilToDouble()
      .clamp(120.0, double.infinity)
      .toDouble();
}

double _homeHeroMinExtent(BuildContext context) =>
    kToolbarHeight * MediaQuery.textScalerOf(context).scale(1);

double _pondHealthCardExtent(BuildContext context) =>
    144 * MediaQuery.textScalerOf(context).scale(1);

String? _mostRecentReading(List<PondModel> ponds) {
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

enum _HomeStatusFilter { all, normal, warning, danger, offline, noData }

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({
    super.key,
    this.nowUtc,
    this.nowProvider,
    this.onAdminAlertsTap,
    this.onAlertsTap,
    this.animateLiveIndicators = true,
  });

  /// Jam UTC opsional untuk snapshot test yang deterministik.
  final DateTime? nowUtc;
  final DateTime Function()? nowProvider;
  final VoidCallback? onAdminAlertsTap;
  final VoidCallback? onAlertsTap;
  final bool animateLiveIndicators;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with TickerProviderStateMixin {
  Timer? _timer;
  Timer? _clockTimer;
  DateTime? _displayNowUtc;
  _HomeStatusFilter _statusFilter = _HomeStatusFilter.all;
  late final AnimationController _entranceController;
  final Map<int, CurvedAnimation> _entranceAnimations = {};
  bool _entranceScheduled = false;
  bool _entranceFinished = false;
  int _entranceSteps = 3;

  @override
  void initState() {
    super.initState();
    _displayNowUtc = widget.nowProvider?.call() ?? DateTime.now().toUtc();
    _entranceController = AnimationController(vsync: this, value: 0);
    _entranceController.addStatusListener(_handleEntranceStatus);
    // Segarkan otomatis tiap 30 detik; tidak ada spanduk/notifikasi ganda.
    _timer = Timer.periodic(
      const Duration(seconds: AppConstants.pondListRefreshSeconds),
      (_) {
        if (mounted) ref.invalidate(pondListProvider);
      },
    );
    if (widget.nowUtc == null) {
      _clockTimer = Timer.periodic(const Duration(minutes: 1), (_) {
        if (!mounted) return;
        setState(() {
          _displayNowUtc = widget.nowProvider?.call() ?? DateTime.now().toUtc();
        });
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _clockTimer?.cancel();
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
    final contentSteps = (pondCount == 0 ? 1 : pondCount) + (isAdmin ? 4 : 3);
    // Batasi durasi awal agar daftar besar tidak membuat masuk layar berlarut.
    _entranceSteps = contentSteps.clamp(3, 8).toInt();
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

  List<PondModel> _filteredPonds(List<PondModel> ponds) => ponds.where((pond) {
    final expected = switch (_statusFilter) {
      _HomeStatusFilter.all => null,
      _HomeStatusFilter.normal => StatusLevels.normal,
      _HomeStatusFilter.warning => StatusLevels.warning,
      _HomeStatusFilter.danger => StatusLevels.danger,
      _HomeStatusFilter.offline => StatusLevels.offline,
      _HomeStatusFilter.noData => StatusLevels.noData,
    };
    return expected == null || pond.displayStatus == expected;
  }).toList();

  Widget _homeFilterChip(String label, _HomeStatusFilter filter) {
    final selected = _statusFilter == filter;
    final keyPart = switch (filter) {
      _HomeStatusFilter.all => 'all',
      _HomeStatusFilter.normal => 'normal',
      _HomeStatusFilter.warning => 'warning',
      _HomeStatusFilter.danger => 'danger',
      _HomeStatusFilter.offline => 'offline',
      _HomeStatusFilter.noData => 'no-data',
    };
    final tokens = context.tokens;
    return AnimatedScale(
      duration: AppMotion.duration(context, AppMotion.fast),
      scale: selected ? 1.03 : 1.0,
      child: ChoiceChip(
        key: Key('home-filter-$keyPart'),
        showCheckmark: false,
        avatar: selected
            ? Icon(Icons.check, size: 16, color: tokens.primary)
            : null,
        selectedColor: tokens.primaryTint,
        labelStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: selected ? tokens.primary : tokens.text,
          fontWeight: FontWeight.w600,
        ),
        label: Text(label),
        selected: selected,
        onSelected: (_) => _selectFilter(filter),
      ),
    );
  }

  void _selectFilter(_HomeStatusFilter filter) {
    if (_statusFilter == filter) return;
    unawaited(AppHaptics.selectionClick());
    setState(() => _statusFilter = filter);
  }

  void _selectSummaryStatus(String level) {
    final filter = switch (level) {
      StatusLevels.normal => _HomeStatusFilter.normal,
      StatusLevels.warning => _HomeStatusFilter.warning,
      StatusLevels.danger => _HomeStatusFilter.danger,
      StatusLevels.offline => _HomeStatusFilter.offline,
      _ => _HomeStatusFilter.noData,
    };
    _selectFilter(filter);
  }

  @override
  Widget build(BuildContext context) {
    final pondsAsync = ref.watch(pondListProvider);
    final user = ref.watch(authProvider).user;
    final isAdmin = user?.role == 'admin';
    final unreadCount = ref.watch(unreadAlertCountProvider).value ?? 0;
    final adminSummaryAsync = isAdmin ? ref.watch(adminSummaryProvider) : null;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final heroExtent = _homeHeroExtent(
      context,
      userName: user?.name,
      roleLabel: user?.roleLabel ?? 'Petugas',
      ponds: pondsAsync.value ?? const <PondModel>[],
      nowUtc: widget.nowUtc ?? _displayNowUtc,
    );
    final heroMinExtent = _homeHeroMinExtent(context);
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
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: _HomeHeroDelegate(
                      minExtent: heroMinExtent,
                      maxExtent: heroExtent,
                      reduceMotion: reduceMotion,
                      builder: (context, collapseProgress) => _staggered(
                        step: 0,
                        reduceMotion: reduceMotion,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: appPageHorizontalPadding,
                          ),
                          child: _HomeHero(
                            userName: user?.name,
                            role: user?.role ?? 'petugas',
                            roleLabel: user?.roleLabel ?? 'Petugas',
                            ponds: ponds,
                            nowUtc: widget.nowUtc ?? _displayNowUtc,
                            unreadCount: unreadCount,
                            collapseProgress: collapseProgress,
                            onAlertsTap: widget.onAlertsTap,
                            onRefresh: _refresh,
                          ),
                        ),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _staggered(
                      step: 1,
                      reduceMotion: reduceMotion,
                      child: _OverlappingHealthSummary(
                        summary: StatusSummary.fromLevels(
                          ponds.map((pond) => pond.displayStatus),
                        ),
                        height: _pondHealthCardExtent(context),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _staggered(
                      step: 2,
                      reduceMotion: reduceMotion,
                      child: SummaryStrip(
                        summary: StatusSummary.fromLevels(
                          ponds.map((pond) => pond.displayStatus),
                        ),
                        onTap: _selectSummaryStatus,
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          _homeFilterChip(AppStrings.filterAllPonds, _HomeStatusFilter.all),
                          _homeFilterChip(AppStrings.filterNormal, _HomeStatusFilter.normal),
                          _homeFilterChip(AppStrings.filterWarning, _HomeStatusFilter.warning),
                          _homeFilterChip(AppStrings.filterDanger, _HomeStatusFilter.danger),
                          _homeFilterChip(AppStrings.filterOffline, _HomeStatusFilter.offline),
                          _homeFilterChip(AppStrings.filterNoData, _HomeStatusFilter.noData),
                        ],
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Text(
                        AppStrings.homePondCount(_filteredPonds(ponds).length),
                        key: const Key('home-filter-count'),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ),
                  if (isAdmin && adminSummaryAsync != null)
                    SliverToBoxAdapter(
                      child: _staggered(
                        step: 3,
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
                        step: isAdmin ? 4 : 3,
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
                    SliverToBoxAdapter(
                      child: AnimatedSwitcher(
                        duration: AppMotion.duration(context, AppMotion.base),
                        child: Column(
                          key: ValueKey<_HomeStatusFilter>(_statusFilter),
                          children: [
                            for (final (index, pond) in _filteredPonds(ponds).indexed)
                              Padding(
                                padding: EdgeInsets.fromLTRB(16, index == 0 ? 4 : 0, 16, 12),
                                child: _staggered(
                                   step: index + (isAdmin ? 4 : 3),
                                  reduceMotion: reduceMotion,
                                  child: RepaintBoundary(
                                    child: PondCard(
                                      pond: pond,
                                      nowUtc: widget.nowUtc ?? _displayNowUtc,
                                      animateLiveIndicator: widget.animateLiveIndicators,
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute<void>(
                                            builder: (_) => PondDetailScreen(pond: pond),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              ),
                            if (_filteredPonds(ponds).isEmpty)
                              const Padding(
                                padding: EdgeInsets.all(24),
                                child: Text(AppStrings.homeFilterEmpty),
                              ),
                          ],
                        ),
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

class _OverlappingHealthSummary extends StatelessWidget {
  const _OverlappingHealthSummary({required this.summary, required this.height});

  static const double overlap = 28;

  final StatusSummary summary;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height - overlap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: -overlap,
            left: appPageHorizontalPadding,
            right: appPageHorizontalPadding,
            height: height,
            child: PondHealthSummaryCard(summary: summary, height: height),
          ),
        ],
      ),
    );
  }
}

class _HomeHeroDelegate extends SliverPersistentHeaderDelegate {
  const _HomeHeroDelegate({
    required this.minExtent,
    required this.maxExtent,
    required this.reduceMotion,
    required this.builder,
  });

  @override
  final double minExtent;

  @override
  final double maxExtent;

  final bool reduceMotion;
  final Widget Function(BuildContext context, double collapseProgress) builder;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final collapseRange = maxExtent - minExtent;
    final progress = reduceMotion
        ? (shrinkOffset > 0 ? 1.0 : 0.0)
        : (collapseRange <= 0
              ? 1.0
              : (shrinkOffset / collapseRange).clamp(0.0, 1.0).toDouble());
    return builder(context, progress);
  }

  @override
  bool shouldRebuild(covariant _HomeHeroDelegate oldDelegate) =>
      minExtent != oldDelegate.minExtent ||
      maxExtent != oldDelegate.maxExtent ||
      reduceMotion != oldDelegate.reduceMotion ||
      builder != oldDelegate.builder;
}

class _HomeHero extends StatelessWidget {
  const _HomeHero({
    this.userName,
    required this.role,
    required this.roleLabel,
    required this.ponds,
    required this.nowUtc,
    required this.unreadCount,
    required this.collapseProgress,
    required this.onAlertsTap,
    required this.onRefresh,
  });

  final String? userName;
  final String role;
  final String roleLabel;
  final List<PondModel> ponds;
  final DateTime? nowUtc;
  final int unreadCount;
  final double collapseProgress;
  final VoidCallback? onAlertsTap;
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
    final detailsFactor = (1 - collapseProgress)
        .clamp(0.0, 1.0)
        .toDouble();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final waterDecoration = IgnorePointer(
      child: CustomPaint(
        painter: _HomeWaterPainter(
          color: t.primaryContrast.withValues(alpha: 0.08),
        ),
      ),
    );

    return Container(
      key: const Key('home-hero'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 4),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: t.primary,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: 0,
            top: 0,
            width: 112,
            height: 92,
            child: reduceMotion
                ? waterDecoration
                : TweenAnimationBuilder<double>(
                    key: const Key('home-water-fade'),
                    tween: Tween<double>(begin: 0, end: 1),
                    duration: AppMotion.duration(context, AppMotion.slow),
                    builder: (context, value, child) => Opacity(
                      opacity: value,
                      child: child,
                    ),
                    child: waterDecoration,
                  ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Text(
                      '${AppStrings.greetingPrefix}$first',
                      key: const Key('home-greeting'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: t.primaryContrast,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    key: const Key('home-alerts'),
                    tooltip: AppStrings.navAlerts,
                    onPressed: onAlertsTap,
                    color: t.primaryContrast,
                    constraints: const BoxConstraints.tightFor(
                      width: 48,
                      height: 48,
                    ),
                    icon: Badge(
                      isLabelVisible: unreadCount > 0,
                      label: Text(
                        '$unreadCount',
                        key: const Key('home-alerts-badge'),
                      ),
                      child: const Icon(Icons.notifications_outlined),
                    ),
                  ),
                  IconButton(
                    key: const Key('home-refresh'),
                    tooltip: 'Segarkan data',
                    onPressed: () async {
                      unawaited(AppHaptics.selectionClick());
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
              ClipRect(
                child: Align(
                  alignment: Alignment.topCenter,
                  heightFactor: detailsFactor,
                  child: Opacity(
                    opacity: detailsFactor,
                    child: IgnorePointer(
                      ignoring: collapseProgress > 0,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.schedule_outlined,
                                  size: 16,
                                  color: t.primaryContrast,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    '${DateFormatter.todayLine(now: nowWib)} WIB',
                                    key: const Key('home-date-line'),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: t.primaryContrast.withValues(
                                        alpha: 0.9,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              updated,
                              key: const Key('home-updated-line'),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: t.primaryContrast.withValues(alpha: 0.9),
                              ),
                            ),
                            const SizedBox(height: 4),
                            RoleChip(
                              label: roleLabel,
                              role: role,
                              onPrimary: true,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

}

class _HomeWaterPainter extends CustomPainter {
  const _HomeWaterPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final center = Offset(size.width + 10, 8);
    for (final radius in [32.0, 52.0, 72.0]) {
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _HomeWaterPainter oldDelegate) =>
      oldDelegate.color != color;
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
class PondCard extends StatelessWidget {
  const PondCard({
    super.key,
    required this.pond,
    required this.onTap,
    this.nowUtc,
    this.animateLiveIndicator = true,
  });

  final PondModel pond;
  final VoidCallback onTap;
  final DateTime? nowUtc;
  final bool animateLiveIndicator;

  @override
  Widget build(BuildContext context) {
    final pond = this.pond;
    final t = context.tokens;
    final theme = Theme.of(context);
    final status = pond.displayStatus;
    final recordedAt = pond.latestReading?.recordedAt ?? pond.lastReadingAt;
    final offline = status == StatusLevels.offline;
    final noData = status == StatusLevels.noData;
    final updateLine = offline || noData || recordedAt == null
        ? DateFormatter.updateLine(recordedAt, offline: offline || noData)
        : 'Diperbarui ${DateFormatter.formatTime(recordedAt)} WIB · ${DateFormatter.relative(recordedAt, now: nowUtc)}';
    final deviceLabel = noData
        ? AppStrings.noDataYet
        : (pond.deviceOffline ? AppStrings.offline : AppStrings.online);
    final deviceColor = noData
        ? t.muted
        : (pond.deviceOffline ? t.offlineColor : t.normalColor);
    final attention =
        status == StatusLevels.warning || status == StatusLevels.danger;
    final aria =
        '${pond.name}, status ${statusLabel(status)}, ${pond.activeAlertsCount} peringatan aktif, $updateLine';

    return Semantics(
      container: true,
      button: true,
      label: aria,
      onTap: onTap,
      child: ExcludeSemantics(
        child: PressableScale(
          onPressed: onTap,
          borderRadius: BorderRadius.circular(AppTheme.radiusCard),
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
            child: Stack(
                  children: [
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      child: Container(width: 4, color: t.baseFor(status)),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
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
                              AnimatedStatusChip(level: status, large: true),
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
                          ParameterTileGrid(
                            tiles: SensorConstants.parameters.map((meta) {
                              return ParameterTile(
                                meta: meta,
                                latest: pond.parameter(meta.key),
                                offline: offline,
                                muted: noData,
                              );
                            }).toList(growable: false),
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
                              if (!pond.deviceOffline && !noData)
                                LivePulseDot(
                                  size: 8,
                                   enabled: animateLiveIndicator,
                                )
                              else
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
                              const SizedBox(width: 4),
                              Icon(
                                Icons.chevron_right,
                                size: 16,
                                color: t.muted,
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
    );
  }
}
