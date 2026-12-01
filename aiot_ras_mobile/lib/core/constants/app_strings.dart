/// Seluruh teks berbahasa Indonesia dalam aplikasi dipusatkan di berkas ini.
library;

class AppStrings {
  AppStrings._();

  // App & Umum
  static const String appTitle = 'AIoT RAS Monitoring';
  static const String appSubtitle = 'Sistem Monitoring Akuakultur Presisi';
  static const String retry = 'Coba Lagi';
  static const String cancel = 'Batal';
  static const String confirm = 'Konfirmasi';
  static const String close = 'Tutup';
  static const String loading = 'Memuat...';
  static const String noData = 'Belum ada data';
  static const String unknownError = 'Terjadi kesalahan yang tidak diketahui.';
  static const String sessionExpired = 'Sesi berakhir, silakan masuk lagi';
  static const String invalidCredentials = 'Email atau kata sandi salah.';
  static const String accessDenied = 'Anda tidak punya akses';
  static const String notFoundError = 'Data tidak ditemukan';
  static const String validationError = 'Data yang dikirim tidak valid.';
  static const String rateLimit = 'Terlalu banyak percobaan, coba lagi sebentar';
  static const String serverError = 'Server bermasalah, coba lagi';
  static const String networkError = 'Tidak dapat terhubung ke server';
  static const String timeoutError = 'Tidak dapat terhubung ke server';

  // Navigasi Bawah
  static const String navHome = 'Beranda';
  static const String navHistory = 'Riwayat';
  static const String navAlerts = 'Peringatan';
  static const String navAccount = 'Akun';

  // Login
  static const String loginTitle = 'Masuk ke Sistem';
  static const String loginDesc = 'Silakan masuk dengan akun terdaftar Anda';
  static const String emailLabel = 'Alamat Email';
  static const String emailHint = 'contoh@ras.local';
  static const String emailRequired = 'Alamat email wajib diisi.';
  static const String emailInvalid = 'Format alamat email tidak valid.';
  static const String passwordLabel = 'Kata Sandi';
  static const String passwordHint = 'Masukkan kata sandi';
  static const String passwordRequired = 'Kata sandi wajib diisi.';
  static const String passwordMinLength = 'Kata sandi minimal 6 karakter.';
  static const String loginButton = 'Masuk';
  static const String loggingIn = 'Memverifikasi...';
  static const String googleLoginButton = 'Masuk dengan Google';
  static const String googleLoginSeparator = 'atau';
  static const String googleAccountNotAllowed =
      'Akun Google ini tidak diizinkan masuk.';
  static const String googleLoginError =
      'Google tidak dapat digunakan saat ini. Silakan coba lagi.';

  // Beranda
  static const String homeTitle = 'Daftar Kolam';
  static const String homeEmpty = 'Tidak ada kolam yang terdaftar.';
  static const String refresh = 'Tarik untuk menyegarkan';
  static const String lastUpdated = 'Terakhir diperbarui: ';
  static const String activeAlerts = 'peringatan aktif';
  static const String deviceOffline = 'Perangkat Offline';
  static const String deviceOnline = 'Perangkat Online';
  static const String greetingPrefix = 'Halo, ';
  static const String greetingFallback = 'Petugas';
  static const String zeroAlerts = '0 peringatan';
  static const String online = 'Online';
  static const String offline = 'Offline';
  static const String noDataYet = 'Belum ada data';
  static const String dataLast = 'Data terakhir';
  static const String filterAllPonds = 'Semua';
  static const String filterNormal = 'Normal';
  static const String filterWarning = 'Waspada';
  static const String filterDanger = 'Bahaya';
  static const String filterOffline = 'Offline';
  static const String filterNoData = 'Tanpa data';
  static const String homeFilterEmpty = 'Tidak ada kolam pada status ini.';
  static String homePondCount(int count) => '$count kolam';

  // Detail Kolam
  static const String pondDetailTitle = 'Kondisi Sensor';
  static const String parameterStatus = 'Status Parameter';
  static const String lastReadingTime = 'Waktu Pembacaan Terakhir';

  // Riwayat
  static const String historyTitle = 'Riwayat Sensor';
  static const String selectParameter = 'Pilih Parameter:';
  static const String range24h = '24 Jam';
  static const String range7d = '7 Hari';
  static const String range30d = '30 Hari';
  static const String range6h = '6 Jam';
  static const String readingsList = 'Daftar Pembacaan';
  static const String normalRange = 'Rentang Normal: ';
  static const String noSeriesData = 'Belum ada data grafik untuk parameter ini.';
  static const String noReadingsData = 'Tidak ada pembacaan pada rentang ini.';
  static const String page = 'Halaman';
  static const String prevPage = 'Sebelumnya';
  static const String nextPage = 'Berikutnya';
  static const String chartView = 'Grafik';
  static const String tableView = 'Tabel';
  static const String resetZoom = 'Reset';
  static const String currentValue = 'Nilai terkini';
  static const String minimum = 'Min';
  static const String average = 'Rata-rata';
  static const String maximum = 'Maks';
  static const String noSeriesInRange = 'Belum ada data pada rentang ini';
  static const String changeRange = 'Ubah rentang';
  static const String chartTableEmpty = 'Belum ada titik data untuk ditampilkan.';
  static const String zoomHint = 'Cubit grafik untuk memperbesar';
  static const String scrubHint = 'Tahan dan geser untuk menelusuri nilai';
  static const String offlineBand = 'Offline';

  // Peringatan
  static const String alertsTitle = 'Daftar Peringatan';
  static const String filterActive = 'Aktif Saja';
  static const String filterAll = 'Semua';
  static const String noAlerts = 'Tidak ada peringatan.';
  static const String markAsRead = 'Tandai Dibaca';
  static const String markAsReadSuccess = 'Peringatan telah ditandai dibaca.';
  static const String isResolved = 'Terselesaikan';
  static const String isActiveAlert = 'Masih Aktif';
  static const String unreadBadge = 'Belum Dibaca';
  static const String groupDanger = 'Bahaya';
  static const String groupWarning = 'Waspada';
  static const String groupResolved = 'Selesai';
  static const String newAlertBanner = 'Peringatan baru';
  static const String closeBanner = 'Tutup';
  static const String viewPond = 'Lihat kolam';
  static const String unreadOnly = 'Belum dibaca';

  // Akun
  static const String accountTitle = 'Akun';
  static const String appVersionLabel = 'Versi aplikasi';
  static const String nameLabel = 'Nama Pengguna';
  static const String roleLabel = 'Peran Akun';
  static const String themeTitle = 'Pilihan Tema';
  static const String themeSystem = 'Mengikuti Sistem';
  static const String themeLight = 'Mode Terang';
  static const String themeDark = 'Mode Gelap';
  static const String logoutButton = 'Keluar dari Aplikasi';
  static const String logoutConfirmTitle = 'Konfirmasi Keluar';
  static const String logoutConfirmDesc = 'Apakah Anda yakin ingin keluar dari akun ini?';

  // Splash
  static const String checkingSession = 'Memeriksa sesi...';
  static const String splashAppName = 'AIoT RAS Monitoring Kolam';
  static const String sessionExpiredSplash = 'Sesi berakhir, silakan masuk lagi';
  static const String serverUnreachableSplash = 'Server tidak terjangkau. Silakan coba masuk lagi.';

  // Pengaturan Notifikasi
  static const String notificationSettingsTitle = 'Pengaturan Notifikasi';
  static const String bannerNotificationLabel = 'Spanduk peringatan di dalam aplikasi';
  static const String bannerNotificationDesc = 'Tampilkan spanduk saat ada peringatan baru';
  static const String vibrateDangerLabel = 'Getar untuk Bahaya';
  static const String vibrateDangerDesc = 'Haptik bergetar singkat untuk peringatan tingkat Bahaya';
  static const String soundNotificationLabel = 'Bunyi';
  static const String soundNotificationDesc = 'Tersedia pada versi Android';
  static const String notificationLevelTitle = 'Pilihan Tingkat Notifikasi';
  static const String levelDangerOnly = 'Bahaya saja';
  static const String levelWarningDanger = 'Waspada dan Bahaya';
  static const String levelAllResolved = 'Semua termasuk Pulih';
  static const String muteOneHourLabel = 'Senyapkan 1 jam';
  static const String muteOneHourDesc = 'Spanduk tidak muncul sementara, lencana tetap bertambah';
  static const String muteOneHourActive = 'Disenyapkan hingga ';
  static const String cancelMute = 'Batalkan Senyap';
  static const String markAllAsRead = 'Tandai semua dibaca';
  static const String statusRecovered = 'Pulih';
  static String extraAlertsLabel(int count) => '+$count peringatan baru';
}
