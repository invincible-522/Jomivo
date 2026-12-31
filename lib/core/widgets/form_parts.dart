import 'package:material_ui/material_ui.dart';

import '../../domain/entities.dart';
import '../../domain/validation.dart';
import '../l10n/strings.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import 'common.dart';

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.error = false});
  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Gap.xl, bottom: Gap.sm),
    child: Text(
      text,
      style: context.texts.titleSmall!.copyWith(
        color: error ? context.colors.expense : null,
      ),
    ),
  );
}

class IssueText extends StatelessWidget {
  const IssueText(this.issue, {super.key});
  final ValidationIssue issue;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Gap.sm),
    child: Semantics(
      liveRegion: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 18,
            color: context.colors.expense,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              context.s.issue(issue),
              style: context.texts.labelMedium,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Scrolling fields above a fixed submit button. Problems show inline, because
/// a snackbar would cover the button.
class FormBody extends StatelessWidget {
  const FormBody({
    super.key,
    required this.children,
    required this.issue,
    required this.buttonLabel,
    required this.busy,
    required this.onSubmit,
    this.color,
  });

  final List<Widget> children;
  final ValidationIssue? issue;
  final String buttonLabel;
  final bool busy;
  final VoidCallback onSubmit;
  final Color? color;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Column(
      children: [
        Expanded(
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(
              Gap.page,
              Gap.sm,
              Gap.page,
              Gap.xl,
            ),
            children: children,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Gap.page,
            Gap.sm,
            Gap.page,
            Gap.md,
          ),
          child: Column(
            children: [
              if (issue case final i?) IssueText(i),
              PrimaryButton(
                label: buttonLabel,
                busy: busy,
                color: color,
                onPressed: onSubmit,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Account choice. With [noneLabel] a last pill picks no account.
class AccountPills extends StatelessWidget {
  const AccountPills({
    super.key,
    required this.accounts,
    required this.selected,
    required this.onPick,
    this.color,
    this.noneLabel,
    this.onPickNone,
  });

  final List<Account> accounts;
  final Account? selected;
  final ValueChanged<Account> onPick;
  final Color? color;
  final String? noneLabel;
  final VoidCallback? onPickNone;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: Gap.sm,
    runSpacing: Gap.sm,
    children: [
      for (final a in accounts)
        ChoicePill(
          label: context.s.accountName(a),
          icon: switch (a.type) {
            AccountType.cash => Icons.payments_outlined,
            AccountType.bank => Icons.account_balance_outlined,
            AccountType.mobile => Icons.phone_android_rounded,
          },
          selected: a.id == selected?.id,
          color: color,
          onTap: () => onPick(a),
        ),
      if (noneLabel case final label?)
        ChoicePill(
          label: label,
          selected: selected == null,
          color: color,
          onTap: onPickNone!,
        ),
    ],
  );
}

class PickerField extends StatelessWidget {
  const PickerField({
    super.key,
    required this.icon,
    required this.semantic,
    required this.text,
    required this.onTap,
  });

  final IconData icon;
  final String semantic;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: semantic,
    child: Material(
      color: context.colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Corner.sm),
        side: BorderSide(color: context.colors.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Gap.md, vertical: 14),
          child: Row(
            children: [
              Icon(icon, size: 18, color: context.colors.accent),
              const SizedBox(width: Gap.sm),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(text, style: context.texts.bodyMedium),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
