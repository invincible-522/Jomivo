import '../../domain/money.dart';
import '../../domain/period.dart';

/// Locale-aware text for numbers and dates.
class Formatter {
  const Formatter({required this.bengali, required this.bengaliDigits});

  final bool bengali;
  final bool bengaliDigits;

  static const _monthsBn = [
    'জানুয়ারি', 'ফেব্রুয়ারি', 'মার্চ', 'এপ্রিল', 'মে', 'জুন', //
    'জুলাই', 'আগস্ট', 'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর',
  ];
  static const _monthsEn = [
    'January', 'February', 'March', 'April', 'May', 'June', //
    'July', 'August', 'September', 'October', 'November', 'December',
  ];
  static const _shortBn = [
    'জানু', 'ফেব', 'মার্চ', 'এপ্রি', 'মে', 'জুন', //
    'জুলা', 'আগ', 'সেপ', 'অক্টো', 'নভে', 'ডিসে',
  ];
  static const _daysBn = [
    'রবিবার',
    'সোমবার',
    'মঙ্গলবার',
    'বুধবার',
    'বৃহস্পতিবার',
    'শুক্রবার',
    'শনিবার', //
  ];
  static const _daysEn = [
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday', //
  ];
  static const _dayShortBn = [
    'রবি',
    'সোম',
    'মঙ্গল',
    'বুধ',
    'বৃহঃ',
    'শুক্র',
    'শনি',
  ];

  String digits(String s) {
    if (!bengali || !bengaliDigits) return s;
    return String.fromCharCodes([
      for (final u in s.codeUnits)
        u >= 0x30 && u <= 0x39 ? u - 0x30 + 0x09E6 : u,
    ]);
  }

  String number(int n) => digits('$n');

  /// ৳1,25,000 — lakh grouping, as used in Bangladesh. The fraction appears
  /// only when there is one.
  String money(int minor, {bool signed = false}) {
    final plain = Money.toPlain(minor.abs());
    final dot = plain.indexOf('.');
    final whole = dot < 0 ? plain : plain.substring(0, dot);
    final frac = dot < 0 ? '' : plain.substring(dot);
    final sign = minor < 0
        ? '−'
        : signed && minor > 0
        ? '+'
        : '';
    return digits('$sign৳${groupLakh(whole)}$frac');
  }

  static String groupLakh(String whole) {
    if (whole.length <= 3) return whole;
    var head = whole.substring(0, whole.length - 3);
    final parts = <String>[whole.substring(whole.length - 3)];
    while (head.length > 2) {
      parts.insert(0, head.substring(head.length - 2));
      head = head.substring(0, head.length - 2);
    }
    if (head.isNotEmpty) parts.insert(0, head);
    return parts.join(',');
  }

  /// Short axis form: 25K, 1.5L, 2Cr.
  String compact(num minor) {
    final v = minor / Money.minorPerMajor;
    final a = v.abs();
    final (div, bn, en) = a >= 1e7
        ? (1e7, 'কো', 'Cr')
        : a >= 1e5
        ? (1e5, 'লা', 'L')
        : a >= 1e3
        ? (1e3, 'হা', 'K')
        : (1.0, '', '');
    final s = (v / div).toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '');
    return digits('$s${bengali ? bn : en}');
  }

  String percent(double ratio, {bool signed = false}) {
    final p = (ratio * 100).round();
    final sign = p < 0
        ? '−'
        : signed && p > 0
        ? '+'
        : '';
    return digits('$sign${p.abs()}%');
  }

  String month(DateTime t) =>
      bengali ? _monthsBn[t.month - 1] : _monthsEn[t.month - 1];
  String monthShort(DateTime t) =>
      bengali ? _shortBn[t.month - 1] : _monthsEn[t.month - 1].substring(0, 3);
  String weekday(DateTime t) => (bengali ? _daysBn : _daysEn)[t.weekday % 7];
  String weekdayShort(DateTime t) => bengali
      ? _dayShortBn[t.weekday % 7]
      : _daysEn[t.weekday % 7].substring(0, 3);

  String monthYear(DateTime t) => digits('${month(t)} ${t.year}');
  String date(DateTime t) => digits('${t.day} ${month(t)} ${t.year}');
  String dayMonth(DateTime t) => digits('${t.day} ${monthShort(t)}');
  String fullDate(DateTime t) => '${weekday(t)}, ${date(t)}';

  String time(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final clock = '$h:${t.minute.toString().padLeft(2, '0')}';
    return digits(
      bengali
          ? '${partOfDayBn(t.hour)} $clock'
          : '$clock ${t.hour < 12 ? 'AM' : 'PM'}',
    );
  }

  static String partOfDayBn(int hour) => switch (hour) {
    < 4 => 'রাত',
    < 6 => 'ভোর',
    < 12 => 'সকাল',
    < 15 => 'দুপুর',
    < 18 => 'বিকাল',
    < 20 => 'সন্ধ্যা',
    _ => 'রাত',
  };

  String period(Period p) => switch (p.kind) {
    PeriodKind.day => date(p.start),
    PeriodKind.month => monthYear(p.start),
    PeriodKind.year => number(p.start.year),
    PeriodKind.week || PeriodKind.custom =>
      p.dayCount == 1
          ? date(p.start)
          : p.start.year == p.lastDay.year
          ? '${dayMonth(p.start)} – ${digits('${p.lastDay.day} ${monthShort(p.lastDay)} ${p.lastDay.year}')}'
          : '${dayMonth(p.start)} ${number(p.start.year)} – ${dayMonth(p.lastDay)} ${number(p.lastDay.year)}',
  };

  String bucket(Bucket b) {
    final s = b.range.start;
    switch (b.unit) {
      case BucketUnit.hours:
        final h = s.hour % 12 == 0 ? 12 : s.hour % 12;
        return digits(bengali ? '$h টা' : '$h${s.hour < 12 ? 'am' : 'pm'}');
      case BucketUnit.day:
        return weekdayShort(s);
      case BucketUnit.week:
        final e = b.range.end;
        final last = DateTime(e.year, e.month, e.day - 1);
        return digits(s.day == last.day ? '${s.day}' : '${s.day}–${last.day}');
      case BucketUnit.month:
        return monthShort(s);
    }
  }
}
