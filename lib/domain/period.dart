import 'entities.dart';

enum PeriodKind { day, week, month, year, custom }

enum BucketUnit { hours, day, week, month }

class Bucket {
  const Bucket(this.range, this.unit);
  final DateRange range;
  final BucketUnit unit;
}

/// A reporting period. Calendar arithmetic uses the DateTime constructor, not
/// Durations, so it stays right across daylight-saving changes.
class Period {
  const Period._(this.kind, this.range);

  factory Period.containing(PeriodKind kind, DateTime t) {
    final (y, m, d) = (t.year, t.month, t.day);
    return switch (kind) {
      PeriodKind.day => Period._(
        kind,
        DateRange(DateTime(y, m, d), DateTime(y, m, d + 1)),
      ),
      // Weeks start on Sunday, as in Bangladesh.
      PeriodKind.week => () {
        final s = d - t.weekday % 7;
        return Period._(
          kind,
          DateRange(DateTime(y, m, s), DateTime(y, m, s + 7)),
        );
      }(),
      PeriodKind.month => Period._(
        kind,
        DateRange(DateTime(y, m), DateTime(y, m + 1)),
      ),
      PeriodKind.year => Period._(
        kind,
        DateRange(DateTime(y), DateTime(y + 1)),
      ),
      PeriodKind.custom => throw ArgumentError('Use Period.custom'),
    };
  }

  /// Both days inclusive.
  factory Period.custom(DateTime first, DateTime last) => Period._(
    PeriodKind.custom,
    DateRange(
      DateTime(first.year, first.month, first.day),
      DateTime(last.year, last.month, last.day + 1),
    ),
  );

  final PeriodKind kind;
  final DateRange range;

  DateTime get start => range.start;
  DateTime get lastDay =>
      DateTime(range.end.year, range.end.month, range.end.day - 1);

  int get dayCount => _daysBetween(range.start, range.end);

  Period shift(int n) {
    final s = range.start;
    return switch (kind) {
      PeriodKind.day => Period.containing(
        kind,
        DateTime(s.year, s.month, s.day + n),
      ),
      PeriodKind.week => Period.containing(
        kind,
        DateTime(s.year, s.month, s.day + 7 * n),
      ),
      PeriodKind.month => Period.containing(
        kind,
        DateTime(s.year, s.month + n),
      ),
      PeriodKind.year => Period.containing(kind, DateTime(s.year + n)),
      PeriodKind.custom => Period._(
        kind,
        DateRange(
          DateTime(s.year, s.month, s.day + dayCount * n),
          DateTime(
            range.end.year,
            range.end.month,
            range.end.day + dayCount * n,
          ),
        ),
      ),
    };
  }

  bool isCurrent(DateTime now) => range.contains(now);

  /// The previous period to compare against. While this period is still running
  /// the previous one is cut at the same elapsed day, so ten days of this month
  /// are compared with ten days of the last one.
  DateRange comparisonRange(DateTime now) {
    final prev = shift(-1).range;
    if (!isCurrent(now)) return prev;
    final elapsed = _daysBetween(range.start, now) + 1;
    final s = prev.start;
    final cut = DateTime(s.year, s.month, s.day + elapsed);
    return DateRange(s, cut.isBefore(prev.end) ? cut : prev.end);
  }

  /// Splits the period into chart bars; buckets cover it exactly once.
  List<Bucket> buckets() {
    final unit = switch (kind) {
      PeriodKind.day => BucketUnit.hours,
      PeriodKind.week => BucketUnit.day,
      PeriodKind.month => BucketUnit.week,
      PeriodKind.year => BucketUnit.month,
      PeriodKind.custom => switch (dayCount) {
        1 => BucketUnit.hours,
        <= 8 => BucketUnit.day,
        <= 56 => BucketUnit.week,
        _ => BucketUnit.month,
      },
    };
    final out = <Bucket>[];
    var s = range.start;
    while (s.isBefore(range.end)) {
      final next = switch (unit) {
        BucketUnit.hours => DateTime(s.year, s.month, s.day, s.hour + 4),
        BucketUnit.day => DateTime(s.year, s.month, s.day + 1),
        BucketUnit.week => DateTime(s.year, s.month, s.day + 7),
        BucketUnit.month => DateTime(s.year, s.month + 1),
      };
      final e = next.isBefore(range.end) ? next : range.end;
      out.add(Bucket(DateRange(s, e), unit));
      s = e;
    }
    return out;
  }

  static int _daysBetween(DateTime a, DateTime b) => DateTime.utc(
    b.year,
    b.month,
    b.day,
  ).difference(DateTime.utc(a.year, a.month, a.day)).inDays;
}

/// yyyymm, the key budgets are stored under.
int monthKey(DateTime t) => t.year * 100 + t.month;
