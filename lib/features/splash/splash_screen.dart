import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_config.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/settings.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_logo.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  /// The bar covers real work: opening and migrating the database.
  Future<void> _start() async {
    setState(() => _failed = false);
    try {
      await Future.wait([
        _c.forward(from: 0).orCancel,
        ref.read(repositoryProvider).watchBalances().first,
      ]);
      if (!mounted) return;
      final done = ref.read(settingsProvider).setupDone;
      context.go(done ? Routes.home : Routes.setup);
    } on TickerCanceled {
      // The screen was closed while loading.
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.colors;
    final intro = CurvedAnimation(
      parent: _c,
      curve: const Interval(0, 0.45, curve: Curves.easeOutCubic),
    );
    return Scaffold(
      body: SafeArea(
        // Fills the screen, and scrolls if a small one cannot hold it.
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Gap.xl),
                child: Column(
                  children: [
                    const Spacer(flex: 5),
                    FadeTransition(
                      opacity: intro,
                      child: ScaleTransition(
                        scale: Tween(begin: 0.9, end: 1.0).animate(intro),
                        child: Column(
                          children: [
                            const AppLogo(size: 104),
                            const SizedBox(height: Gap.xl),
                            Text(
                              AppConfig.appNameBn,
                              style: context.texts.displaySmall,
                            ),
                            Text(
                              AppConfig.appNameEn,
                              style: context.texts.labelMedium!.copyWith(
                                color: p.accent,
                                letterSpacing: 4,
                              ),
                            ),
                            const SizedBox(height: Gap.md),
                            Text(
                              context.s.tagline,
                              textAlign: TextAlign.center,
                              style: context.texts.bodyMedium!.copyWith(
                                color: p.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(flex: 3),
                    SizedBox(
                      height: 72,
                      child: _failed
                          ? Column(
                              children: [
                                Text(context.s.loadFailed),
                                TextButton(
                                  onPressed: _start,
                                  child: Text(context.s.retry),
                                ),
                              ],
                            )
                          : Center(
                              child: SizedBox(
                                width: 120,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(2),
                                  child: AnimatedBuilder(
                                    animation: _c,
                                    builder: (_, _) => LinearProgressIndicator(
                                      value: Curves.easeInOut.transform(
                                        _c.value,
                                      ),
                                      minHeight: 3,
                                      color: p.accent,
                                      backgroundColor: p.surfaceHigh,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                    ),
                    const Spacer(),
                    const SizedBox(height: Gap.xl),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
