import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/common.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    Widget item(int i, IconData icon, IconData active, String label) =>
        Expanded(
          child: _NavItem(
            icon: shell.currentIndex == i ? active : icon,
            label: label,
            selected: shell.currentIndex == i,
            onTap: () {
              HapticFeedback.selectionClick();
              shell.goBranch(i, initialLocation: i == shell.currentIndex);
            },
          ),
        );
    return Scaffold(
      body: shell,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: context.colors.background,
          border: Border(top: BorderSide(color: context.colors.outline)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 68,
            child: Row(
              children: [
                item(0, Icons.home_outlined, Icons.home_rounded, s.home),
                item(
                  1,
                  Icons.insert_chart_outlined_rounded,
                  Icons.insert_chart_rounded,
                  s.reports,
                ),
                Expanded(
                  child: Center(
                    child: Pressable(
                      child: Semantics(
                        button: true,
                        label: s.addTransaction,
                        child: Material(
                          color: context.colors.income,
                          shape: const CircleBorder(),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              context.push(Routes.add);
                            },
                            child: const SizedBox.square(
                              dimension: 54,
                              child: Icon(
                                Icons.add_rounded,
                                size: 30,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                item(
                  2,
                  Icons.donut_large_outlined,
                  Icons.donut_large_rounded,
                  s.budget,
                ),
                item(
                  3,
                  Icons.person_outline_rounded,
                  Icons.person_rounded,
                  s.profile,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? context.colors.accent : context.colors.textMuted;
    return Semantics(
      button: true,
      selected: selected,
      child: InkResponse(
        onTap: onTap,
        radius: 40,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textScaler: TextScaler.noScaling,
              style: context.texts.labelSmall!.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}
