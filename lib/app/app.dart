import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/format/formatter.dart';
import '../core/l10n/strings.dart';
import '../core/theme/app_theme.dart';
import 'app_config.dart';
import 'router.dart';
import 'settings.dart';

class AayByayApp extends ConsumerWidget {
  const AayByayApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (bn, digits) = ref.watch(
      settingsProvider.select((s) => (s.bengali, s.bengaliDigits)),
    );
    return MaterialApp.router(
      title: bn ? AppConfig.appNameBn : AppConfig.appNameEn,
      debugShowCheckedModeBanner: false,
      theme: buildDarkTheme(),
      locale: Locale(bn ? 'bn' : 'en'),
      supportedLocales: const [Locale('bn'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => LocaleScope(
        strings: Strings(bn),
        formatter: Formatter(bengali: bn, bengaliDigits: digits),
        // Large text is respected up to the point where figures still fit.
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.4,
          child: child!,
        ),
      ),
    );
  }
}
