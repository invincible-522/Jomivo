import 'package:aay_byay/domain/entities.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/pump_app.dart';

void main() {
  testWidgets('first run: setup, then add an expense and see it everywhere', (
    tester,
  ) async {
    final repo = await pumpApp(tester);
    expect(find.text('শুরু করা যাক'), findsOneWidget);

    // A name is required.
    await tester.ensureVisible(find.text('শুরু করুন'));
    await tester.tap(find.text('শুরু করুন'));
    await tester.settle();
    expect(find.text('নাম লিখুন'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Karim');
    await tester.enterText(fields.at(2), '৫০০০');
    await tester.enterText(fields.last, '1000');
    await tester.ensureVisible(find.text('শুরু করুন'));
    await tester.settle();
    await tester.tap(find.text('শুরু করুন'));
    await tester.settle();
    expect(find.text('শুভ সন্ধ্যা, Karim'), findsOneWidget);
    expect(find.text('৳5,000'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.settle();
    await tester.tap(find.text('ব্যয় সংরক্ষণ করুন'));
    await tester.settle();
    expect(find.text('টাকার পরিমাণ লিখুন'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('amount')), '1200');
    await tester.tap(find.text('খাবার'));
    await tester.settle();
    await tester.tap(find.text('ব্যয় সংরক্ষণ করুন'));
    await tester.settle();

    expect(find.text('৳3,800'), findsOneWidget);
    expect(find.textContaining('বাজেট ছাড়িয়ে গেছে (120%)'), findsOneWidget);
    expect(await repo.getTransactions(const TransactionFilter()), hasLength(1));
  });

  testWidgets('history: search, swipe to delete, undo', (tester) async {
    final repo = await pumpApp(tester, settings: ready);
    await repo.saveTransaction(
      TransactionDraft(
        id: 'a',
        type: TxType.expense,
        amount: 5000,
        categoryId: 'food',
        accountId: 'cash',
        method: PaymentMethod.cash,
        occurredAt: now,
        description: 'চা',
      ),
    );
    await tester.settle();
    await tester.scrollUntilVisible(find.text('সব দেখুন'), 200);
    await tester.settle();
    await tester.tap(find.text('সব দেখুন'));
    await tester.settle();
    await tester.enterText(find.byKey(const Key('search')), 'xyz');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.settle();
    expect(find.text('কিছু পাওয়া যায়নি'), findsOneWidget);
    await tester.tap(find.text('ফিল্টার মুছুন'));
    await tester.settle();

    final row = find.textContaining('· চা').last;
    await tester.drag(row, const Offset(-350, 0));
    await tester.settle();
    await tester.tap(find.widgetWithText(TextButton, 'বাতিল'));
    await tester.settle();
    expect(find.textContaining('· চা'), findsWidgets);

    await tester.drag(find.textContaining('· চা').last, const Offset(-350, 0));
    await tester.settle();
    await tester.tap(find.widgetWithText(TextButton, 'মুছুন'));
    await tester.settle();
    expect(await repo.getTransactions(const TransactionFilter()), isEmpty);
    await tester.tap(find.text('ফিরিয়ে আনুন'));
    await tester.settle();
    expect(await repo.getTransactions(const TransactionFilter()), hasLength(1));
  });

  testWidgets('lend, get part back, and see the balance follow', (
    tester,
  ) async {
    final ledger = await pumpApp(tester, settings: ready);
    await ledger.setOpeningBalance('cash', 100000);
    await tester.settle();
    await tester.scrollUntilVisible(find.text('ধার-দেনা'), 200);
    await tester.ensureVisible(find.text('ধার-দেনা'));
    await tester.settle();
    await tester.tap(find.text('ধার-দেনা'));
    await tester.settle();
    await tester.tap(find.text('ধার দেওয়া যোগ করুন'));
    await tester.settle();
    await tester.tap(find.text('সংরক্ষণ করুন'));
    await tester.settle();
    expect(find.text('নাম লিখুন'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('person')), 'রহিম');
    await tester.enterText(find.byKey(const Key('amount')), '600');
    await tester.tap(find.text('সংরক্ষণ করুন'));
    await tester.settle();
    await tester.tap(find.text('রহিম'));
    await tester.settle();
    await tester.tap(find.text('ফেরত পেয়েছি'));
    await tester.settle();
    await tester.enterText(find.byKey(const Key('repayment')), '700');
    await tester.tap(find.text('সংরক্ষণ করুন'));
    await tester.settle();
    expect(find.text('বাকি টাকার চেয়ে বেশি দেওয়া যাবে না'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('repayment')), '250');
    await tester.tap(find.text('সংরক্ষণ করুন'));
    await tester.settle();
    expect(find.text('৳350'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.settle();
    await tester.tap(find.byType(BackButton));
    await tester.settle();
    await tester.drag(find.byType(ListView).first, const Offset(0, 600));
    await tester.settle();
    expect(find.text('৳650'), findsOneWidget);
  });

  testWidgets('create a goal and reach it', (tester) async {
    await pumpApp(tester, settings: ready);
    await tester.scrollUntilVisible(find.text('সঞ্চয় লক্ষ্য'), 200);
    await tester.ensureVisible(find.text('সঞ্চয় লক্ষ্য'));
    await tester.settle();
    await tester.tap(find.text('সঞ্চয় লক্ষ্য'));
    await tester.settle();
    await tester.tap(find.text('নতুন লক্ষ্য'));
    await tester.settle();
    await tester.enterText(find.byKey(const Key('goalName')), 'সাইকেল');
    await tester.enterText(find.byKey(const Key('target')), '1000');
    await tester.enterText(find.byKey(const Key('saved')), '400');
    await tester.tap(find.text('সংরক্ষণ করুন'));
    await tester.settle();
    expect(find.text('40%'), findsOneWidget);
    await tester.tap(find.text('সাইকেল'));
    await tester.settle();
    await tester.tap(find.text('টাকা জমান'));
    await tester.settle();
    await tester.enterText(find.byType(TextField), '600');
    await tester.tap(find.text('সংরক্ষণ করুন'));
    await tester.settle();
    expect(find.textContaining('অভিনন্দন'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
  });
}
