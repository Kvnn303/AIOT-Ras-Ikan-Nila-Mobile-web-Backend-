import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../features/alerts/data/notification_settings_model.dart';
import '../../../features/alerts/notification_settings_provider.dart';
import '../../../shared/widgets/app_page.dart';
import '../../../theme/app_theme.dart';

/// Layar pengaturan notifikasi (DESIGN.md 6.11).
///
/// Dapat diakses dari Akun > Pengaturan Notifikasi.
class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(notificationSettingsProvider);
    final notifier = ref.read(notificationSettingsProvider.notifier);
    final t = context.tokens;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.notificationSettingsTitle),
      ),
      body: SafeArea(
        child: AppPage(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
            // ─── Bagian sakelar ───────────────────────────────────────────
            _SectionHeader(title: AppStrings.notificationSettingsTitle),
            _Card(
              child: Column(
                children: [
                  SwitchListTile(
                    key: const Key('notif-banner-switch'),
                    title: Text(
                      AppStrings.bannerNotificationLabel,
                      style: theme.textTheme.bodyMedium,
                    ),
                    subtitle: Text(
                      AppStrings.bannerNotificationDesc,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: t.muted),
                    ),
                    value: settings.bannerEnabled,
                    onChanged: (v) => notifier.updateSettings(
                      settings.copyWith(bannerEnabled: v),
                    ),
                  ),
                  if (settings.bannerEnabled) ...[
                    const Divider(height: 1),
                    SwitchListTile(
                      key: const Key('notif-vibrate-switch'),
                      title: Text(
                        AppStrings.vibrateDangerLabel,
                        style: theme.textTheme.bodyMedium,
                      ),
                      subtitle: Text(
                        AppStrings.vibrateDangerDesc,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: t.muted),
                      ),
                      value: settings.vibrateDanger,
                      onChanged: (v) => notifier.updateSettings(
                        settings.copyWith(vibrateDanger: v),
                      ),
                    ),
                  ],
                  const Divider(height: 1),
                  // Bunyi: selalu disabled (hanya Android)
                  SwitchListTile(
                    key: const Key('notif-sound-switch'),
                    title: Text(
                      AppStrings.soundNotificationLabel,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: t.muted),
                    ),
                    subtitle: Text(
                      AppStrings.soundNotificationDesc,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: t.muted),
                    ),
                    value: false,
                    onChanged: null, // selalu disabled
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ─── Pilihan tingkat notifikasi ───────────────────────────────
            _SectionHeader(title: AppStrings.notificationLevelTitle),
            _Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: SegmentedButton<NotificationLevelFilter>(
                  key: const Key('notif-level-segment'),
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: NotificationLevelFilter.dangerOnly,
                      label: Text(AppStrings.levelDangerOnly),
                    ),
                    ButtonSegment(
                      value: NotificationLevelFilter.warningAndDanger,
                      label: Text(AppStrings.levelWarningDanger),
                    ),
                    ButtonSegment(
                      value: NotificationLevelFilter.allWithResolved,
                      label: Text(AppStrings.levelAllResolved),
                    ),
                  ],
                  selected: {settings.levelFilter},
                  onSelectionChanged: settings.bannerEnabled
                      ? (set) => notifier.updateSettings(
                            settings.copyWith(levelFilter: set.first),
                          )
                      : null,
                ),
              ),
            ),

            const SizedBox(height: 20),

            // ─── Senyap sementara ─────────────────────────────────────────
            _SectionHeader(title: AppStrings.muteOneHourLabel),
            _Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: settings.isMuted
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${AppStrings.muteOneHourActive}'
                            '${_formatMuteTime(settings.mutedUntil!)}',
                            style: theme.textTheme.bodyMedium
                                ?.copyWith(color: t.muted),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton(
                            key: const Key('notif-cancel-mute'),
                            onPressed: notifier.unmute,
                            child:
                                const Text(AppStrings.cancelMute),
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppStrings.muteOneHourDesc,
                            style: theme.textTheme.bodySmall
                                ?.copyWith(color: t.muted),
                          ),
                          const SizedBox(height: 12),
                          FilledButton(
                            key: const Key('notif-mute-button'),
                            onPressed: settings.bannerEnabled
                                ? notifier.muteForOneHour
                                : null,
                            child:
                                const Text(AppStrings.muteOneHourLabel),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

  static String _formatMuteTime(DateTime dt) {
    final wib = dt.toUtc().add(const Duration(hours: 7));
    final hour = wib.hour.toString().padLeft(2, '0');
    final minute = wib.minute.toString().padLeft(2, '0');
    return '$hour:$minute WIB';
  }
}

// ─── Widget pembantu ─────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(color: t.muted),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Material(
      color: t.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        side: BorderSide(color: t.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}
