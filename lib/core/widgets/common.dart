import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities.dart';
import '../l10n/strings.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import 'category_icons.dart';

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Gap.lg),
    this.onTap,
  });

  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Corner.lg),
      side: BorderSide(color: context.colors.outline.withValues(alpha: 0.6)),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: padding, child: child),
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(title, style: context.texts.titleMedium),
            ),
            if (subtitle case final t?) Text(t, style: context.texts.bodySmall),
          ],
        ),
      ),
      ?trailing,
    ],
  );
}

/// For [Scaffold.bottomNavigationBar], so that a snackbar floats above the
/// action instead of covering it.
class BottomAction extends StatelessWidget {
  const BottomAction({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(Gap.page, Gap.sm, Gap.page, Gap.md),
      child: child,
    ),
  );
}

/// Scales down slightly while pressed.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child});
  final Widget child;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  void _set(bool v) => setState(() => _down = v);

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => _set(true),
    onPointerUp: (_) => _set(false),
    onPointerCancel: (_) => _set(false),
    child: AnimatedScale(
      scale: _down ? 0.97 : 1,
      duration: const Duration(milliseconds: 110),
      child: widget.child,
    ),
  );
}

/// Full-width primary action that disables itself while work is running.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.color,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final Color? color;

  @override
  Widget build(BuildContext context) => Pressable(
    child: SizedBox(
      width: double.infinity,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: color,
          foregroundColor: color == null || color == context.colors.income
              ? Colors.white
              : context.colors.background,
        ),
        onPressed: busy ? null : onPressed,
        child: busy
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(label),
      ),
    ),
  );
}

/// Counts from the old amount to the new one.
class AnimatedMoney extends StatelessWidget {
  const AnimatedMoney(this.minor, {super.key, this.style});
  final int minor;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: minor.toDouble()),
    duration: const Duration(milliseconds: 600),
    curve: Curves.easeOutCubic,
    builder: (context, v, _) {
      // Whole taka while moving; the exact amount once it settles.
      final shown = v == minor ? minor : (v ~/ 100) * 100;
      return FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Text(context.f.money(shown), style: style, maxLines: 1),
      );
    },
  );
}

class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 42,
  });

  factory IconBadge.category(Category c, {double size = 42}) => IconBadge(
    icon: categoryIcon(c.iconKey),
    color: Color(c.colorValue),
    size: size,
  );

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(size * 0.32),
    ),
    child: Icon(icon, size: size * 0.5, color: color),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(Gap.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconBadge(icon: icon, color: context.colors.accent, size: 56),
          const SizedBox(height: Gap.lg),
          Text(
            title,
            style: context.texts.titleMedium,
            textAlign: TextAlign.center,
          ),
          if (message case final m?) ...[
            const SizedBox(height: Gap.xs),
            Text(
              m,
              style: context.texts.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
          if (action case final a?) ...[const SizedBox(height: Gap.lg), a],
        ],
      ),
    ),
  );
}

/// Loading, error and data states for one provider, handled the same everywhere.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({
    super.key,
    required this.value,
    required this.builder,
    this.skeletonHeight = 96,
    this.onRetry,
  });

  final AsyncValue<T> value;
  final Widget Function(T) builder;
  final double skeletonHeight;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    if (value.hasValue) return builder(value.requireValue);
    if (value.hasError) {
      return EmptyState(
        icon: Icons.error_outline_rounded,
        title: context.s.loadFailed,
        action: onRetry == null
            ? null
            : OutlinedButton(onPressed: onRetry, child: Text(context.s.retry)),
      );
    }
    return Skeleton(height: skeletonHeight);
  }
}

class Skeleton extends StatefulWidget {
  const Skeleton({super.key, required this.height});
  final double height;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    lowerBound: 0.45,
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _c,
    child: Container(
      height: widget.height,
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(Corner.lg),
      ),
    ),
  );
}

class ChoicePill extends StatelessWidget {
  const ChoicePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.color,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.colors.income;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(Corner.sm),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: selected
                ? c.withValues(alpha: 0.16)
                : context.colors.surface,
            borderRadius: BorderRadius.circular(Corner.sm),
            border: Border.all(color: selected ? c : context.colors.outline),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 18,
                  color: selected ? c : context.colors.textMuted,
                ),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  style: context.texts.labelMedium!.copyWith(
                    color: selected
                        ? context.colors.text
                        : context.colors.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Equal-width single choice with a sliding highlight.
class SegmentedTabs<T> extends StatelessWidget {
  const SegmentedTabs({
    super.key,
    required this.values,
    required this.selected,
    required this.label,
    required this.onChanged,
    this.colorOf,
  });

  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onChanged;
  final Color Function(T)? colorOf;

  @override
  Widget build(BuildContext context) {
    final color = colorOf?.call(selected) ?? context.colors.surfaceHigh;
    final n = values.length;
    final i = values.indexOf(selected);
    final onColor =
        ThemeData.estimateBrightnessForColor(color) == Brightness.light ||
            color == context.colors.expense
        ? context.colors.background
        : Colors.white;
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(Corner.md),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: AlignmentDirectional(
              n == 1 ? 0 : -1 + 2 * i / (n - 1),
              0,
            ),
            child: FractionallySizedBox(
              widthFactor: 1 / n,
              heightFactor: 1,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(Corner.sm),
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (final v in values)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: v == selected,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onChanged(v);
                      },
                      child: Center(
                        child: Text(
                          label(v),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.texts.labelMedium!.copyWith(
                            fontWeight: FontWeight.w600,
                            color: v == selected
                                ? onColor
                                : context.colors.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Always-visible currency sign for amount fields.
InputDecoration amountDecoration(
  BuildContext context, {
  String? error,
  Color? fill,
}) => InputDecoration(
  prefixIcon: Center(
    widthFactor: 1,
    child: Padding(
      padding: const EdgeInsetsDirectional.only(start: 16, end: 6),
      child: Text(
        '৳',
        style: context.texts.titleMedium!.copyWith(
          color: context.colors.accent,
        ),
      ),
    ),
  ),
  prefixIconConstraints: const BoxConstraints(minHeight: 48),
  hintText: context.f.digits('0'),
  errorText: error,
  fillColor: fill,
);

/// Accepts up to ten digits and two decimals, from either keyboard.
class AmountInputFormatter extends TextInputFormatter {
  static final _ok = RegExp(r'^[0-9০-৯]{0,10}(\.[0-9০-৯]{0,2})?$');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue old,
    TextEditingValue next,
  ) => _ok.hasMatch(next.text) ? next : old;
}

void showMessage(
  BuildContext context,
  String text, {
  SnackBarAction? action,
  bool error = false,
}) {
  final p = context.colors;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: Duration(seconds: action == null ? 3 : 5),
        persist: false,
        action: action,
        content: Row(
          children: [
            Icon(
              error
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              color: error ? p.expense : p.income,
              size: 20,
            ),
            const SizedBox(width: Gap.sm),
            Expanded(child: Text(text)),
          ],
        ),
      ),
    );
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
  bool destructive = false,
}) async {
  final s = context.s;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(
            s.cancel,
            style: TextStyle(color: context.colors.textMuted),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(
            action,
            style: TextStyle(
              color: destructive
                  ? context.colors.expense
                  : context.colors.accent,
            ),
          ),
        ),
      ],
    ),
  );
  return ok ?? false;
}
