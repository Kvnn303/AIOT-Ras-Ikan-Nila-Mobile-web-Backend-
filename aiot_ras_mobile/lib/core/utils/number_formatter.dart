/// Format angka sesuai DESIGN.md 5.3: desimal koma, ribuan titik.
/// Ditulis manual agar tidak bergantung pada inisialisasi locale.
class NumberFormatter {
  NumberFormatter._();

  static const String emptyValue = '—';

  /// [value] dengan [decimals] angka desimal: 7.2 → "7,20" (2 desimal).
  static String decimal(num? value, int decimals) {
    if (value == null) return emptyValue;
    final fixed = value.toDouble().toStringAsFixed(decimals);
    final negative = fixed.startsWith('-');
    final body = negative ? fixed.substring(1) : fixed;
    final parts = body.split('.');
    final grouped = _groupThousands(parts.first);
    final text = parts.length > 1 ? '$grouped,${parts[1]}' : grouped;
    return negative ? '-$text' : text;
  }

  /// Angka tanpa desimal bila bulat: 80.0 → "80", 80.5 → "80,5".
  /// [maxDecimals] mengikuti aturan parameter backend (`SensorParameter`),
  /// mis. amonia 3 desimal dan parameter lain 2 desimal.
  static String trim(num? value, {int maxDecimals = 2}) {
    if (value == null) return emptyValue;
    final int places = maxDecimals < 0 ? 0 : maxDecimals;
    final double d = value.toDouble();
    if (d == d.roundToDouble()) return _groupThousands(d.toStringAsFixed(0));

    final fixed = d.toStringAsFixed(places);
    final negative = fixed.startsWith('-');
    var text = negative ? fixed.substring(1) : fixed;
    while (text.endsWith('0')) {
      text = text.substring(0, text.length - 1);
    }
    if (text.endsWith('.')) text = text.substring(0, text.length - 1);
    final parts = text.split('.');
    final grouped = _groupThousands(parts.first);
    final formatted = parts.length > 1 ? '$grouped,${parts[1]}' : grouped;
    return negative ? '-$formatted' : formatted;
  }

  /// Nilai + satuan: "7,2 pH".
  static String withUnit(num? value, int decimals, String unit) {
    final text = decimal(value, decimals);
    if (text == emptyValue) return text;
    return unit.isEmpty ? text : '$text $unit';
  }

  static String _groupThousands(String digits) {
    if (digits.length <= 3) return digits;
    final buffer = StringBuffer();
    final firstGroup = digits.length % 3;
    if (firstGroup > 0) {
      buffer.write(digits.substring(0, firstGroup));
      if (digits.length > firstGroup) buffer.write('.');
    }
    for (var i = firstGroup; i < digits.length; i += 3) {
      buffer.write(digits.substring(i, i + 3));
      if (i + 3 < digits.length) buffer.write('.');
    }
    return buffer.toString();
  }
}
