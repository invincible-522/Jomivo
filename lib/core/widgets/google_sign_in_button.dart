import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/settings.dart';
import '../../app/sign_in.dart';
import '../l10n/strings.dart';
import 'common.dart';

class GoogleSignInButton extends ConsumerStatefulWidget {
  const GoogleSignInButton({super.key, this.onSignedIn});
  final ValueChanged<SignedInAccount>? onSignedIn;

  @override
  ConsumerState<GoogleSignInButton> createState() => _GoogleSignInButtonState();
}

class _GoogleSignInButtonState extends ConsumerState<GoogleSignInButton> {
  bool _busy = false;

  Future<void> _signIn() async {
    final s = context.s;
    final service = ref.read(signInServiceProvider);
    if (!service.available) {
      showMessage(context, s.signInUnavailable, error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      final account = await service.signIn();
      if (!mounted) return;
      if (account == null) {
        showMessage(context, s.signInCancelled, error: true);
      } else {
        await ref
            .read(settingsProvider.notifier)
            .update((v) => v.copyWith(accountEmail: account.email));
        if (mounted) widget.onSignedIn?.call(account);
      }
    } catch (_) {
      if (mounted) showMessage(context, s.signInFailed, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: OutlinedButton.icon(
      onPressed: _busy ? null : _signIn,
      icon: _busy
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.mail_outline_rounded, size: 20),
      label: Text(context.s.signInWithGmail),
    ),
  );
}
