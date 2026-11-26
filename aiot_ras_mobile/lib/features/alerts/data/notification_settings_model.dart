/// Model konfigurasi pengaturan notifikasi mobile (DESIGN.md 6.11).
library;

enum NotificationLevelFilter {
  dangerOnly,
  warningAndDanger,
  allWithResolved,
}

class NotificationSettings {
  const NotificationSettings({
    this.bannerEnabled = true,
    this.vibrateDanger = true,
    this.soundEnabled = false,
    this.levelFilter = NotificationLevelFilter.warningAndDanger,
    this.mutedUntil,
  });

  /// Sakelar "Spanduk peringatan di dalam aplikasi" (default: hidup)
  final bool bannerEnabled;

  /// Sakelar "Getar untuk Bahaya" (default: hidup, HapticFeedback)
  final bool vibrateDanger;

  /// Sakelar "Bunyi" (default: mati; hanya bila sudah didukung di Android)
  final bool soundEnabled;

  /// Pilihan tingkat notifikasi
  final NotificationLevelFilter levelFilter;

  /// Bisu sementara hingga waktu tertentu ("Senyapkan 1 jam")
  final DateTime? mutedUntil;

  /// Apakah saat ini sedang dalam masa senyap
  bool get isMuted {
    if (mutedUntil == null) return false;
    return DateTime.now().isBefore(mutedUntil!);
  }

  /// Menilai apakah spanduk harus ditampilkan berdasarkan tingkat peringatan
  bool shouldShowForLevel(String level, {bool isResolved = false}) {
    if (!bannerEnabled) return false;
    if (isMuted) return false;

    if (isResolved) {
      return levelFilter == NotificationLevelFilter.allWithResolved;
    }

    return switch (levelFilter) {
      NotificationLevelFilter.dangerOnly => level == 'danger',
      NotificationLevelFilter.warningAndDanger =>
        level == 'danger' || level == 'warning',
      NotificationLevelFilter.allWithResolved => true,
    };
  }

  NotificationSettings copyWith({
    bool? bannerEnabled,
    bool? vibrateDanger,
    bool? soundEnabled,
    NotificationLevelFilter? levelFilter,
    DateTime? mutedUntil,
    bool clearMute = false,
  }) =>
      NotificationSettings(
        bannerEnabled: bannerEnabled ?? this.bannerEnabled,
        vibrateDanger: vibrateDanger ?? this.vibrateDanger,
        soundEnabled: soundEnabled ?? this.soundEnabled,
        levelFilter: levelFilter ?? this.levelFilter,
        mutedUntil: clearMute ? null : (mutedUntil ?? this.mutedUntil),
      );

  Map<String, dynamic> toJson() => {
        'banner_enabled': bannerEnabled,
        'vibrate_danger': vibrateDanger,
        'sound_enabled': soundEnabled,
        'level_filter': levelFilter.name,
        'muted_until': mutedUntil?.toIso8601String(),
      };

  factory NotificationSettings.fromJson(Map<String, dynamic> json) {
    return NotificationSettings(
      bannerEnabled: json['banner_enabled'] as bool? ?? true,
      vibrateDanger: json['vibrate_danger'] as bool? ?? true,
      soundEnabled: json['sound_enabled'] as bool? ?? false,
      levelFilter: NotificationLevelFilter.values.firstWhere(
        (e) => e.name == json['level_filter'],
        orElse: () => NotificationLevelFilter.warningAndDanger,
      ),
      mutedUntil: json['muted_until'] != null
          ? DateTime.tryParse(json['muted_until'] as String)
          : null,
    );
  }
}
