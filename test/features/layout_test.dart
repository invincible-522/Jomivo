import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../support/pump_app.dart';

void main() {
  testWidgets('setup fits a small phone with large text', (tester) async {
    await pumpApp(tester, size: const Size(320, 568), textScale: 1.4);
    await tester.ensureVisible(find.text('নমুনা তথ্য দিয়ে দেখুন'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  for (final (name, size, scale, bn) in [
    ('small phone, large text', const Size(320, 568), 1.4, true),
    ('small phone, English', const Size(320, 568), 1.0, false),
    ('large phone', const Size(430, 932), 1.0, true),
    ('tablet', const Size(820, 1180), 1.0, true),
  ]) {
    testWidgets('every tab lays out without overflow: $name', (tester) async {
      await pumpApp(
        tester,
        settings: {...ready, 'bengali': bn},
        sample: true,
        size: size,
        textScale: scale,
      );
      Future<void> scrollThrough() async {
        for (var i = 0; i < 6; i++) {
          await tester.drag(
            find.byType(ListView).last,
            const Offset(0, -400),
            warnIfMissed: false,
          );
          await tester.pumpAndSettle();
        }
      }

      await scrollThrough();
      for (final icon in [
        Icons.insert_chart_outlined_rounded,
        Icons.donut_large_outlined,
        Icons.person_outline_rounded,
      ]) {
        await tester.tap(find.byIcon(icon).last);
        await tester.pumpAndSettle();
        await scrollThrough();
      }
      await tester.tap(find.byIcon(Icons.add_rounded).last);
      await tester.pumpAndSettle();
      await scrollThrough();
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();

      final router = GoRouter.of(tester.element(find.byType(Scaffold).last));
      for (final path in [
        '/debts',
        '/debts/new/borrowed',
        '/debts/sample-debt-0',
        '/goals',
        '/goals/new',
        '/goals/sample-goal-0',
      ]) {
        router.push(path);
        await tester.pumpAndSettle();
        await scrollThrough();
      }
      expect(tester.takeException(), isNull);
    });
  }
}
