import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_motion.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/screens/main_nav_screen.dart';
import '../../../core/widgets/staggered_entrance.dart';
import '../../../shared/widgets/app_logo.dart';
import '../../../theme/app_theme.dart';
import '../../auth/screens/login_screen.dart';

/// Layar pembuka (splash) mobile sesuai DESIGN.md 6.11:
/// - Latar `primary`
/// - Logo original di tengah dalam wadah membulat (radius 12, border token)
/// - Nama "AIoT RAS Monitoring Kolam" (putih penuh / #06282C penuh di gelap)
/// - Keterangan "Memeriksa sesi..." (putih 85% / #06282C 85% di gelap)
/// - Garis kemajuan tipis di bawah
/// - Minimal 1,0 detik, maksimal batas 8 detik
/// - Transisi memudar 200 ms, hormati kurangi animasi
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({
    super.key,
    this.minimumDisplayDuration = const Duration(seconds: 1),
    this.animationDuration = AppMotion.slow,
    this.transitionDuration = const Duration(milliseconds: 200),
  });

  final Duration minimumDisplayDuration;
  final Duration animationDuration;
  final Duration transitionDuration;

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  static const Duration _maxTimeout = Duration(seconds: 8);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _runSplashFlow();
    });
  }

  Future<void> _runSplashFlow() async {
    if (!mounted) return;
    final stopwatch = Stopwatch()..start();

    SessionStatus status;
    try {
      // Jalankan pemeriksaan sesi dengan batas timeout 8 detik
      status = await ref
          .read(authProvider.notifier)
          .checkSession()
          .timeout(_maxTimeout);
    } catch (_) {
      // Timeout atau galat tak terduga -> arahkan ke Masuk dengan pesan jelas
      status = SessionStatus.serverUnreachable;
    }

    // Pastikan tampil minimal 1,0 detik
    final elapsed = stopwatch.elapsed;
    if (elapsed < widget.minimumDisplayDuration) {
      await Future<void>.delayed(widget.minimumDisplayDuration - elapsed);
    }

    if (!mounted) return;

    _navigate(status);
  }

  void _navigate(SessionStatus status) {
    final Widget targetScreen = switch (status) {
      SessionStatus.authenticated => const MainNavScreen(),
      SessionStatus.unauthenticated => const LoginScreen(),
      SessionStatus.expired => const LoginScreen(
          initialMessage: AppStrings.sessionExpiredSplash,
        ),
      SessionStatus.serverUnreachable => const LoginScreen(
          initialMessage: AppStrings.serverUnreachableSplash,
        ),
    };

    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    if (disableAnimations) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => targetScreen),
      );
    } else {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder<void>(
          transitionDuration: AppMotion.duration(
            context,
            widget.transitionDuration,
          ),
          pageBuilder: (context, animation, secondaryAnimation) => targetScreen,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    // DESIGN.md 2.3 & 6.11:
    // Terang: putih penuh (kontras 5.97) dan putih 85% (kontras 4.79)
    // Gelap: #06282C penuh (kontras 7.45) dan #06282C 85% (kontras 5.52)
    final titleColor = isDark
        ? const Color(0xFF06282C)
        : const Color(0xFFFFFFFF);
    final descColor = isDark
        ? const Color(0xD906282C)
        : const Color(0xD9FFFFFF);
    final progressTrackColor = isDark
        ? const Color(0x3306282C)
        : const Color(0x33FFFFFF);

    return Scaffold(
      backgroundColor: t.primary,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(flex: 3),
              StaggeredEntrance(
                index: 0,
                duration: widget.animationDuration,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0.92, end: 1),
                  duration: AppMotion.duration(context, widget.animationDuration),
                  curve: AppMotion.entranceCurve,
                  builder: (context, scale, child) => Transform.scale(
                    scale: AppMotion.reduceMotion(context) ? 1 : scale,
                    child: child,
                  ),
                  child: const AppLogo(size: AppLogoSize.medium),
                ),
              ),
              const SizedBox(height: 20),
              StaggeredEntrance(
                index: 1,
                duration: widget.animationDuration,
                child: Text(
                  AppStrings.splashAppName,
                  style: TextStyle(
                    color: titleColor,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.2,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 8),
              StaggeredEntrance(
                index: 2,
                duration: widget.animationDuration,
                child: Text(
                  AppStrings.checkingSession,
                  style: TextStyle(
                    color: descColor,
                    fontSize: 13,
                    fontWeight: FontWeight.normal,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const Spacer(flex: 2),
              SizedBox(
                width: 140,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    minHeight: 2.5,
                    value: disableAnimations ? 1.0 : null,
                    semanticsLabel: AppStrings.checkingSession,
                    backgroundColor: progressTrackColor,
                    valueColor: AlwaysStoppedAnimation<Color>(titleColor),
                  ),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
