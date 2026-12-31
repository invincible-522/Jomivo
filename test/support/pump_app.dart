import 'package:aay_byay/app/app.dart';
import 'package:aay_byay/app/providers.dart';
import 'package:aay_byay/app/settings.dart';
import 'package:aay_byay/app/sign_in.dart';
import 'package:aay_byay/data/db/database.dart';
import 'package:aay_byay/data/repositories/ledger_repository.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

final now = DateTime(2026, 5, 10, 19, 30);

Future<LedgerRepository> pumpApp(
  WidgetTester tester, {
  Map<String, Object> settings = const {},
  bool sample = false,
  SignInService? signIn,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);

  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(settings);
  final prefs = await SharedPreferencesWithCache.create(
    cacheOptions: const SharedPreferencesWithCacheOptions(
      allowList: SettingsNotifier.keys,
    ),
  );
  final db = AppDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: true,
    ),
  );
  final repo = LedgerRepository(db, now: () => now);
  if (sample) await repo.loadSampleData();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        preferencesProvider.overrideWithValue(prefs),
        databaseProvider.overrideWithValue(db),
        if (signIn != null) signInServiceProvider.overrideWithValue(signIn),
        clockProvider.overrideWithValue(() => now),
      ],
      child: const AayByayApp(),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

const ready = {'setupDone': true, 'userName': 'Karim', 'bengali': true};

extension Settle on WidgetTester {
  /// pumpAndSettle stops once no frame is scheduled, which can be before a
  /// database stream has answered; this gives the answer time to arrive.
  Future<void> settle() async {
    for (var i = 0; i < 5; i++) {
      await pumpAndSettle();
    }
  }
}
