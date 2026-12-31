import 'package:aay_byay/core/format/formatter.dart';
import 'package:aay_byay/domain/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses amounts to paisa without floating point', () {
    expect(Money.parse('1250'), 125000);
    expect(Money.parse('0.1'), 10);
    expect(Money.parse('0.29'), 29);
    expect(Money.parse('1,25,000.50'), 12500050);
    expect(Money.parse('১২৫০.৫০'), 125050);
    expect(Money.parse('.5'), 50);
  });
  test('rejects what is not an amount', () {
    for (final s in ['', '.', 'abc', '-5', '1.234', '1.2.3', '12345678901']) {
      expect(Money.parse(s), isNull, reason: s);
    }
  });
  test('plain text round-trips', () {
    for (final v in [0, 1, 99, 100, 12345, Money.maxMinor]) {
      expect(Money.parse(Money.toPlain(v)), v);
    }
    expect(Money.toPlain(-50), '-0.50');
  });

  const en = Formatter(bengali: false, bengaliDigits: false);
  const bn = Formatter(bengali: true, bengaliDigits: true);
  test('formats with lakh grouping and signs', () {
    expect(en.money(12500000), '৳1,25,000');
    expect(en.money(1234567850), '৳1,23,45,678.50');
    expect(en.money(99900), '৳999');
    expect(en.money(-50), '−৳0.50');
    expect(en.money(500, signed: true), '+৳5');
    expect(en.money(0, signed: true), '৳0');
    expect(bn.money(12500000), '৳১,২৫,০০০');
  });
  test('compact axis labels', () {
    expect(en.compact(2500000), '25K');
    expect(en.compact(15000000), '1.5L');
    expect(bn.compact(2500000), '২৫হা');
  });
  test('time uses the Bengali part of day', () {
    const f = Formatter(bengali: true, bengaliDigits: false);
    expect(f.time(DateTime(2026, 1, 1, 19, 5)), 'সন্ধ্যা 7:05');
    expect(en.time(DateTime(2026, 1, 1, 0, 5)), '12:05 AM');
    expect(en.time(DateTime(2026, 1, 1, 12)), '12:00 PM');
  });
}
