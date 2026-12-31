import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'app_config.dart';

class SignedInAccount {
  const SignedInAccount({required this.email, this.name = ''});
  final String email;
  final String name;
}

abstract interface class SignInService {
  /// False when this build has no Google client id or the platform lacks it.
  bool get available;

  /// Null when no account was chosen.
  Future<SignedInAccount?> signIn();
  Future<void> signOut();
}

/// Replaced in tests.
final signInServiceProvider = Provider<SignInService>(
  (_) => GoogleSignInService(),
);

/// Identifies the user on this phone. Nothing is uploaded: cloud sync does not
/// exist yet.
class GoogleSignInService implements SignInService {
  Future<void>? _ready;

  @override
  bool get available =>
      AppConfig.googleServerClientId.isNotEmpty &&
      GoogleSignIn.instance.supportsAuthenticate();

  Future<void> _init() async {
    try {
      await (_ready ??= GoogleSignIn.instance.initialize(
        serverClientId: AppConfig.googleServerClientId,
      ));
    } catch (_) {
      _ready = null; // so the next tap can try again
      rethrow;
    }
  }

  @override
  Future<SignedInAccount?> signIn() async {
    await _init();
    try {
      final a = await GoogleSignIn.instance.authenticate();
      return SignedInAccount(email: a.email, name: a.displayName ?? '');
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }
  }

  @override
  Future<void> signOut() async {
    if (!available) return;
    await _init();
    await GoogleSignIn.instance.signOut();
  }
}
