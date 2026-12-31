/// Money is always an integer number of minor units (paisa).
/// Doubles never enter a financial calculation.
abstract final class Money {
  static const int minorPerMajor = 100;

  /// ৳ 9,999,999,999.99 — far above personal use, far below int overflow.
  static const int maxMinor = 999999999999;

  static const _bnZero = 0x09E6;

  /// Converts Bengali digits to ASCII so both keyboards work everywhere.
  static String normalizeDigits(String input) {
    final out = StringBuffer();
    for (final r in input.runes) {
      out.writeCharCode(
        r >= _bnZero && r <= _bnZero + 9 ? r - _bnZero + 0x30 : r,
      );
    }
    return out.toString();
  }

  /// Parses "1,250.5" or "১২৫০.৫০" to minor units; null when not a valid amount.
  static int? parse(String input) {
    final s = normalizeDigits(input).replaceAll(RegExp(r'[,\s৳]'), '');
    final m = RegExp(r'^(\d{0,10})(?:\.(\d{0,2}))?$').firstMatch(s);
    if (m == null) return null;
    final whole = m.group(1)!;
    final frac = m.group(2) ?? '';
    if (whole.isEmpty && frac.isEmpty) return null;
    return (int.tryParse(whole) ?? 0) * minorPerMajor +
        int.parse(frac.padRight(2, '0'));
  }

  /// Plain "1250.50" / "1250" form, for editing fields and CSV.
  static String toPlain(int minor, {bool alwaysFraction = false}) {
    final a = minor.abs();
    final frac = a % minorPerMajor;
    final sign = minor < 0 ? '-' : '';
    final whole = a ~/ minorPerMajor;
    if (frac == 0 && !alwaysFraction) return '$sign$whole';
    return '$sign$whole.${frac.toString().padLeft(2, '0')}';
  }
}
