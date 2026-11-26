import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/account/screens/account_screen.dart';
import '../../features/alerts/alert_providers.dart';
import '../../features/alerts/data/alert_model.dart';
import '../../features/alerts/notification_settings_provider.dart';
import '../../features/alerts/screens/alerts_screen.dart';
import '../../features/alerts/services/notification_service.dart';
import '../../features/pond/screens/home_screen.dart';
import '../../features/readings/screens/history_screen.dart';
import '../../shared/widgets/alert_banner.dart';
import '../constants/app_strings.dart';
import '../providers/app_providers.dart';

/// Navigasi utama + spanduk peringatan dalam aplikasi (DESIGN.md 6.9).
///
/// Polling 30 detik HANYA saat aplikasi di latar depan; saat aplikasi
/// tersembunyi timer dihentikan dan langsung dicek lagi ketika kembali aktif.
class MainNavScreen extends ConsumerStatefulWidget {
  const MainNavScreen({super.key});

  @override
  ConsumerState<MainNavScreen> createState() => _MainNavScreenState();
}

class _MainNavScreenState extends ConsumerState<MainNavScreen>
    with WidgetsBindingObserver {
  static const Duration pollInterval = Duration(seconds: 30);
  static const Duration warningBannerDuration = Duration(seconds: 8);

  int _currentIndex = 0;

  final _screens = const [
    HomeScreen(),
    HistoryScreen(),
    AlertsScreen(),
    AccountScreen(),
  ];

  StreamSubscription<InAppNotificationEvent>? _notificationSub;
  Timer? _pollTimer;
  Timer? _bannerTimer;
  Timer? _clearBannerTimer; // H-7: simpan agar bisa dibatalkan
  AlertModel? _banner;
  bool _bannerIsResolved = false;
  int _bannerExtra = 0;
  bool _bannerVisible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Hubungkan dengan NotificationService
    final notifService = ref.read(notificationServiceProvider);
    _notificationSub = notifService.notificationStream.listen((event) {
      if (!mounted) return;
      _showBanner(
        event.alert,
        isResolved: event.isResolved,
        extraCount: event.extraCount,
      );
    });

    _startPolling();
    _pollAlerts();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopPolling();
    _notificationSub?.cancel();
    _bannerTimer?.cancel();
    _clearBannerTimer?.cancel(); // H-7
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startPolling();
      _pollAlerts();
    } else {
      // Latar belakang: tidak ada polling (DESIGN.md 6.9).
      _stopPolling();
    }
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(pollInterval, (_) => _pollAlerts());
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<void> _pollAlerts() async {
    try {
      final activeResult = await ref
          .read(alertRepositoryProvider)
          .listAlerts(activeOnly: true, perPage: 60);
      if (!mounted) return;

      final resolvedResult = await ref
          .read(alertRepositoryProvider)
          .listAlerts(activeOnly: false, perPage: 20);
      if (!mounted) return;

      // Lencana tab ikut diperbarui dari sumber yang sama.
      ref.invalidate(unreadAlertCountProvider);

      await ref.read(notificationServiceProvider).processAlerts(
            activeAlerts: activeResult.data,
            resolvedAlerts: resolvedResult.data,
          );
    } catch (_) {
      // Gagal sesaat tidak boleh mengganggu; polling berikutnya mencoba lagi.
    }
  }

  void _showBanner(
    AlertModel alert, {
    bool isResolved = false,
    required int extraCount,
  }) {
    _bannerTimer?.cancel();
    _clearBannerTimer?.cancel(); // H-7: batalkan timer clear yang tertunda
    setState(() {
      _banner = alert;
      _bannerIsResolved = isResolved;
      _bannerExtra = extraCount;
      _bannerVisible = true;
    });

    if (isResolved) {
      // Pulih hilang dalam 5 detik (DESIGN.md 204)
      _bannerTimer = Timer(const Duration(seconds: 5), _dismissBanner);
    } else if (alert.level != 'danger') {
      // Bahaya bertahan sampai ditutup; Waspada hilang sendiri (8 detik).
      _bannerTimer = Timer(warningBannerDuration, _dismissBanner);
    }
  }

  void _dismissBanner() {
    _bannerTimer?.cancel();
    _bannerTimer = null;
    if (!mounted) return;
    setState(() => _bannerVisible = false);
    // Tunggu animasi keluar sebelum membuang isi spanduk (H-7: simpan timer).
    _clearBannerTimer?.cancel();
    _clearBannerTimer = Timer(const Duration(milliseconds: 220), () {
      if (!mounted) return;
      setState(() => _banner = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final unreadAlertsAsync = ref.watch(unreadAlertCountProvider);
    final unreadCount = unreadAlertsAsync.value ?? 0;
    final badgeLabel = unreadCount > 99 ? '99+' : '$unreadCount';
    // C-4: hormati kurangi animasi (reduce motion)
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(index: _currentIndex, children: _screens),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              // C-3: sembunyikan dari semantik saat tidak terlihat
              child: ExcludeSemantics(
                excluding: !_bannerVisible,
                child: AnimatedSlide(
                  offset: _bannerVisible ? Offset.zero : const Offset(0, -1.2),
                  // C-4: dur. 0 jika disableAnimations
                  duration: disableAnimations
                      ? Duration.zero
                      : const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  child: IgnorePointer(
                    ignoring: !_bannerVisible,
                    child: _banner == null
                        ? const SizedBox.shrink()
                        : AlertBanner(
                            alert: _banner!,
                            isResolved: _bannerIsResolved,
                            extraCount: _bannerExtra,
                            onDismiss: _dismissBanner,
                            onTap: () {
                              setState(() => _currentIndex = 2);
                              _dismissBanner();
                            },
                          ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) {
          setState(() {
            _currentIndex = idx;
          });
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.water_outlined),
            selectedIcon: Icon(Icons.water),
            label: AppStrings.navHome,
          ),
          const NavigationDestination(
            icon: Icon(Icons.show_chart_outlined),
            selectedIcon: Icon(Icons.show_chart),
            label: AppStrings.navHistory,
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: unreadCount > 0,
              label: Text(badgeLabel),
              child: const Icon(Icons.notifications_none_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: unreadCount > 0,
              label: Text(badgeLabel),
              child: const Icon(Icons.notifications),
            ),
            label: AppStrings.navAlerts,
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: AppStrings.navAccount,
          ),
        ],
      ),
    );
  }
}
