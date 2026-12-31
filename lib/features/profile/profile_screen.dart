import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/settings.dart';
import '../../app/sign_in.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/amount_sheet.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_parts.dart';
import '../../core/widgets/google_sign_in_button.dart';
import '../../core/widgets/institution_name.dart';
import '../../domain/entities.dart';
import '../../domain/validation.dart';

/// What exists today: name, sign-in, language, accounts and data. Security and
/// backup join this screen when they work.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.s, f = context.f, p = context.colors;
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final balances = ref.watch(balancesProvider).value?.byAccount ?? const {};
    final sample = ref.watch(hasSampleDataProvider).value ?? false;
    Widget title(String t) => Padding(
      padding: const EdgeInsets.only(top: Gap.xl, bottom: Gap.md),
      child: SectionTitle(t),
    );
    return Scaffold(
      appBar: AppBar(title: Text(s.profile)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.page, Gap.sm, Gap.page, Gap.xl),
        children: [
          AppCard(
            onTap: () => showDialog<void>(
              context: context,
              builder: (_) => const _NameDialog(),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: p.surfaceHigh,
                  child: ExcludeSemantics(
                    child: Text(
                      settings.userName.isEmpty
                          ? ''
                          : settings.userName.characters.first.toUpperCase(),
                      style: context.texts.titleLarge!.copyWith(
                        color: p.accent,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: Gap.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(settings.userName, style: context.texts.titleMedium),
                      const SizedBox(height: Gap.xs),
                      const InstitutionName(),
                    ],
                  ),
                ),
                Icon(
                  Icons.edit_outlined,
                  size: 18,
                  color: p.textMuted,
                  semanticLabel: s.edit,
                ),
              ],
            ),
          ),
          title(s.signInSection),
          if (settings.accountEmail.isEmpty)
            const GoogleSignInButton()
          else
            AppCard(
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      s.signedInAs(settings.accountEmail),
                      style: context.texts.bodyMedium,
                    ),
                  ),
                  TextButton(
                    onPressed: () => _signOut(context, ref),
                    child: Text(s.signOut),
                  ),
                ],
              ),
            ),
          title(s.accounts),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (i, a) in accounts.indexed) ...[
                  if (i > 0) const Divider(),
                  ListTile(
                    title: Text(
                      s.accountName(a),
                      style: context.texts.titleSmall,
                    ),
                    subtitle: Text(
                      s.opening(f.money(a.openingBalance)),
                      style: context.texts.bodySmall,
                    ),
                    trailing: Text(
                      f.money(balances[a.id] ?? 0),
                      style: context.texts.titleSmall,
                    ),
                    onTap: () => showAmountSheet(
                      context,
                      title: s.openingBalance,
                      hint: s.accountName(a),
                      initial: a.openingBalance,
                      allowZero: true,
                      onSave: (v) => ref
                          .read(repositoryProvider)
                          .setOpeningBalance(a.id, v),
                    ),
                  ),
                ],
              ],
            ),
          ),
          title(s.preferences),
          SegmentedTabs<bool>(
            values: const [true, false],
            selected: settings.bengali,
            label: (v) => v ? 'বাংলা' : 'English',
            onChanged: (v) => notifier.update((s) => s.copyWith(bengali: v)),
          ),
          if (settings.bengali)
            SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              title: Text(s.bengaliDigits, style: context.texts.bodyMedium),
              value: settings.bengaliDigits,
              onChanged: (v) =>
                  notifier.update((s) => s.copyWith(bengaliDigits: v)),
            ),
          title(s.data),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.phone_android_rounded,
                      color: p.accent,
                      size: 20,
                    ),
                    const SizedBox(width: Gap.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.storedLocally,
                            style: context.texts.titleSmall,
                          ),
                          Text(
                            s.storedLocallyBody,
                            style: context.texts.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (sample) ...[
                  const Divider(height: Gap.xxl),
                  Text(s.sampleActive, style: context.texts.titleSmall),
                  const SizedBox(height: Gap.md),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => _removeSample(context, ref),
                      child: Text(s.removeSample),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(signInServiceProvider).signOut();
      await ref
          .read(settingsProvider.notifier)
          .update((s) => s.copyWith(accountEmail: ''));
    } catch (_) {
      if (context.mounted) {
        showMessage(context, context.s.signOutFailed, error: true);
      }
    }
  }

  Future<void> _removeSample(BuildContext context, WidgetRef ref) async {
    final s = context.s;
    final ok = await confirm(
      context,
      title: s.removeSample,
      body: s.removeSampleBody,
      action: s.delete,
      destructive: true,
    );
    if (!ok) return;
    try {
      await ref.read(repositoryProvider).removeSampleData();
      if (context.mounted) showMessage(context, s.sampleRemoved);
    } catch (_) {
      if (context.mounted) showMessage(context, s.deleteFailed, error: true);
    }
  }
}

class _NameDialog extends ConsumerStatefulWidget {
  const _NameDialog();

  @override
  ConsumerState<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends ConsumerState<_NameDialog> {
  late final _c = TextEditingController(
    text: ref.read(settingsProvider).userName,
  );
  late final _institution = TextEditingController(
    text: ref.read(settingsProvider).institution,
  );
  String? _error;

  @override
  void dispose() {
    _c.dispose();
    _institution.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _c.text.trim();
    if (name.isEmpty) {
      setState(() => _error = context.s.nameRequired);
      return;
    }
    await ref
        .read(settingsProvider.notifier)
        .update(
          (s) =>
              s.copyWith(userName: name, institution: _institution.text.trim()),
        );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(context.s.edit),
    scrollable: true,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(context.s.yourName),
        TextField(
          controller: _c,
          autofocus: true,
          maxLength: 40,
          decoration: InputDecoration(errorText: _error, counterText: ''),
          textInputAction: TextInputAction.next,
        ),
        FieldLabel(context.s.institutionOptional),
        TextField(
          key: const Key('institution'),
          controller: _institution,
          maxLength: maxNameLength,
          decoration: const InputDecoration(counterText: ''),
          onSubmitted: (_) => _save(),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.s.cancel),
      ),
      TextButton(onPressed: _save, child: Text(context.s.save)),
    ],
  );
}
