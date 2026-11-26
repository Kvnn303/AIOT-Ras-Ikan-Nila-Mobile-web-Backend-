import 'package:intl/intl.dart';

/// Format waktu tampilan sesuai DESIGN.md 5.3 dan backend `TimeDisplay.php`:
/// - Selalu WIB (Asia/Jakarta), format 24 jam `08:33`.
/// - Data disimpan UTC; konversi hanya saat tampil (WIB = UTC+7, tanpa DST).
/// - Waktu relatif berbahasa Indonesia.
class DateFormatter {
  DateFormatter._();

  static const Duration _wibOffset = Duration(hours: 7);
  static const String wibLabel = 'WIB';

  static final _fmtDateTime = DateFormat('d MMM yyyy, HH:mm', 'id_ID');
  static final _fmtDate = DateFormat('d MMM yyyy', 'id_ID');
  static final _fmtTime = DateFormat('HH:mm', 'id_ID');
  static final _fmtLongDate = DateFormat('EEEE, d MMMM yyyy', 'id_ID');
  static final _fmtDayShort = DateFormat('EEEE, d MMM', 'id_ID');
  static final _fmtWeekdayDay = DateFormat('EEE d', 'id_ID');
  static final _fmtDayMonth = DateFormat('d MMM', 'id_ID');

  /// ISO 8601 → DateTime WIB (naif, tanpa toLocal agar tidak ikut zona perangkat).
  static DateTime? parseWib(String? isoString) {
    if (isoString == null || isoString.isEmpty) return null;
    try {
      return DateTime.parse(isoString).toUtc().add(_wibOffset);
    } catch (_) {
      return null;
    }
  }

  /// Waktu sekarang dalam WIB (untuk sapaan/tanggal).
  static DateTime nowWib() => DateTime.now().toUtc().add(_wibOffset);

  /// "15 Nov 2026, 19:45" (WIB)
  static String formatDateTime(String? isoString) {
    final dt = parseWib(isoString);
    if (dt == null) return isoString ?? '-';
    return _fmtDateTime.format(dt);
  }

  static String formatDate(String? isoString) {
    final dt = parseWib(isoString);
    if (dt == null) return isoString ?? '-';
    return _fmtDate.format(dt);
  }

  /// "08:33" (WIB)
  static String formatTime(String? isoString) {
    final dt = parseWib(isoString);
    if (dt == null) return isoString ?? '-';
    return _fmtTime.format(dt);
  }

  /// "Rabu, 18 November 2026" (WIB)
  static String formatLongDate(String? isoString) {
    final dt = parseWib(isoString);
    if (dt == null) return isoString ?? '-';
    return _fmtLongDate.format(dt);
  }

  /// "Rabu, 18 Nov" (WIB)
  static String formatDayShort(String? isoString) {
    final dt = parseWib(isoString);
    if (dt == null) return isoString ?? '-';
    return _fmtDayShort.format(dt);
  }

  /// "Rabu, 18 Nov · 08:44" dari waktu sekarang (WIB).
  static String todayLine({DateTime? now}) {
    final dt = (now ?? nowWib()).add(Duration.zero);
    return '${_fmtDayShort.format(dt)} · ${_fmtTime.format(dt)}';
  }

  /// Waktu relatif: "baru saja", "11 menit lalu", "2 jam lalu", "kemarin",
  /// "3 hari lalu". Selisih dihitung dari instan UTC agar tidak terpengaruh
  /// zona waktu perangkat.
  static String relative(String? isoString, {DateTime? now}) {
    if (isoString == null || isoString.isEmpty) return '-';
    final DateTime instant;
    try {
      instant = DateTime.parse(isoString).toUtc();
    } catch (_) {
      return '-';
    }
    final current = (now ?? DateTime.now()).toUtc();
    var diff = current.difference(instant);
    if (diff.isNegative) diff = Duration.zero;
    if (diff.inSeconds < 60) return 'baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    if (diff.inDays == 1) return 'kemarin';
    return '${diff.inDays} hari lalu';
  }

  /// Baris pembaruan kartu kolam (DESIGN.md 6.2/5.3).
  /// Offline: "Data terakhir 08:33"; normal: "Diperbarui 08:33 · 11 menit lalu".
  static String updateLine(String? isoString, {required bool offline}) {
    if (isoString == null || isoString.isEmpty) {
      return 'Belum ada data dari perangkat';
    }
    if (offline) return 'Data terakhir ${formatTime(isoString)}';
    return 'Diperbarui ${formatTime(isoString)} · ${relative(isoString)}';
  }

  /// Nama hari ini dalam bahasa Indonesia, mis. "Rabu".
  static String weekday(DateTime dt) => DateFormat('EEEE', 'id_ID').format(dt);

  /// Jam "08:33" dari DateTime WIB.
  static String clock(DateTime dt) => _fmtTime.format(dt);

  /// Milidetik epoch (UTC) → DateTime WIB naif.
  static DateTime wibFromMillis(double millis) =>
      DateTime.fromMillisecondsSinceEpoch(
        millis.round(),
        isUtc: true,
      ).add(_wibOffset);

  /// Label sumbu X grafik: `08:00` (24 jam), `Sel 17` (7 hari), `17 Nov` (30 hari).
  static String axisTime(double millis) =>
      _fmtTime.format(wibFromMillis(millis));

  static String axisWeekdayDay(double millis) =>
      _fmtWeekdayDay.format(wibFromMillis(millis));

  static String axisDayMonth(double millis) =>
      _fmtDayMonth.format(wibFromMillis(millis));

  /// Waktu lengkap WIB dari milidetik epoch (bilah baca grafik).
  static String dateTimeFromMillis(double millis) =>
      _fmtDateTime.format(wibFromMillis(millis));
}
