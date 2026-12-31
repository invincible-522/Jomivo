import 'package:jomivo/app/sign_in.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/pump_app.dart';

class FakeSignIn implements SignInService {
  FakeSignIn({this.available = true, this.account});
  @override
  final bool available;
  SignedInAccount? account;
  bool fails = false;

  @override
  Future<SignedInAccount?> signIn() async =>
      fails ? throw StateError('offline') : account;
  @override
  Future<void> signOut() async {}
}

const button = 'Gmail দিয়ে লগইন করুন';

void main() {
  testWidgets('signing in at setup fills the name; own organisation shows', (
    tester,
  ) async {
    final service = FakeSignIn()..fails = true;
    await pumpApp(tester, signIn: service);
    await tester.tap(find.text(button));
    await tester.settle();
    expect(find.textContaining('লগইন করা যায়নি'), findsOneWidget);
    expect(find.text(button), findsOneWidget);

    service
      ..fails = false
      ..account = const SignedInAccount(email: 'a@example.com', name: 'Karim');
    await tester.tap(find.text(button));
    await tester.settle();
    expect(find.text('a@example.com দিয়ে লগইন করা আছে'), findsOneWidget);
    expect(find.text('Karim'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(1), 'আমার দোকান');
    await tester.pump(const Duration(seconds: 5));
    await tester.ensureVisible(find.text('শুরু করুন'));
    await tester.settle();
    await tester.tap(find.text('শুরু করুন'));
    await tester.settle();
    expect(find.textContaining('Karim'), findsOneWidget);
    expect(find.text('আমার দোকান'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.person_outline_rounded).last);
    await tester.settle();
    await tester.tap(find.text('লগআউট'));
    await tester.settle();
    expect(find.text(button), findsOneWidget);
  });

  testWidgets('where sign-in is unavailable, the button says so', (
    tester,
  ) async {
    await pumpApp(tester, signIn: FakeSignIn(available: false));
    await tester.tap(find.text(button));
    await tester.settle();
    expect(find.textContaining('এখনো চালু হয়নি'), findsOneWidget);
  });

  testWidgets('cancelling does not sign in', (tester) async {
    await pumpApp(tester, signIn: FakeSignIn());
    await tester.tap(find.text(button));
    await tester.settle();
    expect(find.text('লগইন সম্পন্ন হয়নি'), findsOneWidget);
    expect(find.text(button), findsOneWidget);
  });
}
