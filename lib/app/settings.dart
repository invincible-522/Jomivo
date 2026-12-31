import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  const AppSettings({
    this.setupDone = false,
    this.userName = '',
    this.institution = '',
    this.accountEmail = '',
    this.bengali = true,
    this.bengaliDigits = false,
    this.balanceHidden = false,
  });

  final bool setupDone;
  final String userName;

  /// Optional name of a business, school or other organisation.
  final String institution;

  /// Empty when signed out.
  final String accountEmail;
  final bool bengali;
  final bool bengaliDigits;
  final bool balanceHidden;

  AppSettings copyWith({
    bool? setupDone,
    String? userName,
    String? institution,
    String? accountEmail,
    bool? bengali,
    bool? bengaliDigits,
    bool? balanceHidden,
  }) => AppSettings(
    setupDone: setupDone ?? this.setupDone,
    userName: userName ?? this.userName,
    institution: institution ?? this.institution,
    accountEmail: accountEmail ?? this.accountEmail,
    bengali: bengali ?? this.bengali,
    bengaliDigits: bengaliDigits ?? this.bengaliDigits,
    balanceHidden: balanceHidden ?? this.balanceHidden,
  );
}

/// Overridden in main() once the preferences are loaded.
final preferencesProvider = Provider<SharedPreferencesWithCache>(
  (_) => throw UnimplementedError(),
);

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

class SettingsNotifier extends Notifier<AppSettings> {
  static const keys = {
    'setupDone',
    'userName',
    'institution',
    'accountEmail',
    'bengali',
    'bengaliDigits',
    'balanceHidden',
  };

  SharedPreferencesWithCache get _p => ref.read(preferencesProvider);

  @override
  AppSettings build() => AppSettings(
    setupDone: _p.getBool('setupDone') ?? false,
    userName: _p.getString('userName') ?? '',
    institution: _p.getString('institution') ?? '',
    accountEmail: _p.getString('accountEmail') ?? '',
    bengali: _p.getBool('bengali') ?? true,
    bengaliDigits: _p.getBool('bengaliDigits') ?? false,
    balanceHidden: _p.getBool('balanceHidden') ?? false,
  );

  /// Writes first, then updates the UI, so the screen never shows a setting
  /// that was not stored.
  Future<void> update(AppSettings Function(AppSettings) change) async {
    final next = change(state);
    await Future.wait([
      _p.setBool('setupDone', next.setupDone),
      _p.setString('userName', next.userName),
      _p.setString('institution', next.institution),
      _p.setString('accountEmail', next.accountEmail),
      _p.setBool('bengali', next.bengali),
      _p.setBool('bengaliDigits', next.bengaliDigits),
      _p.setBool('balanceHidden', next.balanceHidden),
    ]);
    state = next;
  }
}
