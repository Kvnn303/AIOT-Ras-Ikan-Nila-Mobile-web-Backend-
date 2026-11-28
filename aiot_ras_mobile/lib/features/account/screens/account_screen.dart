import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/providers/app_providers.dart';
import '../../../shared/widgets/app_logo.dart';
import '../../../shared/widgets/app_page.dart';
import '../../../theme/app_theme.dart';
import '../../auth/screens/login_screen.dart';
import 'notification_settings_screen.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final currentTheme = ref.watch(themeProvider);
    final t = context.tokens;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.accountTitle)),
      body: SafeArea(
        child: AppPage(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              const Center(child: AppLogo(size: AppLogoSize.medium)),
              const SizedBox(height: 16),
              // Kartu profil: nama, email, peran.
              Container(
                key: const Key('account-profile-card'),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: t.surface,
                  borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                  border: Border.all(color: t.border),
                ),
                child: Row(
                  children: [
                    ExcludeSemantics(
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: t.primaryTint,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            _initials(user?.name),
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: t.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.name ?? 'Pengguna',
                            key: const Key('account-name'),
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            user?.email ?? '-',
                            key: const Key('account-email'),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: t.muted,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: t.primaryTint,
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusChip,
                              ),
                            ),
                            child: Text(
                              user?.roleLabel ?? 'Petugas',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: t.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              Text(
                AppStrings.themeTitle,
                style: theme.textTheme.titleSmall?.copyWith(color: t.muted),
              ),
              const SizedBox(height: 8),
              SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.system,
                    icon: Icon(Icons.brightness_auto_outlined),
                    label: Text(AppStrings.themeSystem),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    icon: Icon(Icons.light_mode_outlined),
                    label: Text(AppStrings.themeLight),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    icon: Icon(Icons.dark_mode_outlined),
                    label: Text(AppStrings.themeDark),
                  ),
                ],
                selected: {currentTheme},
                onSelectionChanged: (set) {
                  ref.read(themeProvider.notifier).setTheme(set.first);
                },
              ),
              const SizedBox(height: 16),
              // ─── Navigasi ke Pengaturan Notifikasi ───────────────────
              Material(
                color: t.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                  side: BorderSide(color: t.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  key: const Key('account-notification-settings'),
                  leading: Icon(
                    Icons.notifications_outlined,
                    color: t.primary,
                  ),
                  title: Text(
                    AppStrings.notificationSettingsTitle,
                    style: theme.textTheme.bodyMedium,
                  ),
                  trailing: Icon(
                    Icons.chevron_right,
                    color: t.muted,
                  ),
                  onTap: () => Navigator.push<void>(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const NotificationSettingsScreen(),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              MergeSemantics(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: t.surface,
                    borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                    border: Border.all(color: t.border),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, size: 20, color: t.muted),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          AppStrings.appVersionLabel,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                      Text(
                        AppConstants.appVersion,
                        key: const Key('account-app-version'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: t.muted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              FilledButton.tonalIcon(
                key: const Key('account-logout'),
                icon: const Icon(Icons.logout),
                label: const Text(AppStrings.logoutButton),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  foregroundColor: t.dangerOn,
                  backgroundColor: t.dangerContainer,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusButton),
                  ),
                ),
                onPressed: () => _confirmLogout(context, ref),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _initials(String? name) {
    final text = (name ?? '').trim();
    if (text.isEmpty) return 'P';
    final parts = text.split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts[1].substring(0, 1))
        .toUpperCase();
  }

  void _confirmLogout(BuildContext context, WidgetRef ref) {
    showDialog<void>(
      context: context,
      builder: (ctx) {
        final t = ctx.tokens;
        return AlertDialog(
          title: const Text(AppStrings.logoutConfirmTitle),
          content: const Text(AppStrings.logoutConfirmDesc),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text(AppStrings.cancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: t.dangerColor),
              onPressed: () async {
                Navigator.pop(ctx);
                await ref.read(authProvider.notifier).logout();
                if (!context.mounted) return;
                Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                  MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
                  (_) => false,
                );
              },
              child: const Text(AppStrings.confirm),
            ),
          ],
        );
      },
    );
  }
}
