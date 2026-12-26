/// Supabase Auth behind [AuthGateway]. Together with
/// supabase_profile_repository.dart and main.dart the only code that
/// imports supabase_flutter.
library;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/account.dart';
import '../account/backend_account_service.dart';

class SupabaseAuthGateway implements AuthGateway {
  SupabaseAuthGateway(this._client);

  final SupabaseClient _client;

  @override
  BackendUser? get user {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    return BackendUser(
      isAnonymous: user.isAnonymous,
      provider: _providerOf(user),
      email: user.email,
    );
  }

  @override
  Stream<void> get changes => _client.auth.onAuthStateChange.map((_) {});

  @override
  Future<void> signInAnonymously() =>
      _run(() => _client.auth.signInAnonymously());

  @override
  Future<void> link(SignInProvider provider, IdentityToken token) async {
    try {
      await _client.auth.linkIdentityWithIdToken(
        provider: _oauth(provider),
        idToken: token.idToken,
        nonce: token.nonce,
      );
    } on AuthException catch (error) {
      if (error.code == 'identity_already_exists' ||
          error.message.toLowerCase().contains('already linked')) {
        throw const IdentityInUse();
      }
      throw AccountException(error.message);
    } on Exception catch (error) {
      throw AccountException('$error');
    }
  }

  @override
  Future<void> signIn(SignInProvider provider, IdentityToken token) => _run(
    () => _client.auth.signInWithIdToken(
      provider: _oauth(provider),
      idToken: token.idToken,
      nonce: token.nonce,
    ),
  );

  @override
  Future<void> signOut() => _run(() => _client.auth.signOut());

  /// The delete-account function in supabase/functions. The client sends
  /// the user's own access token with the call.
  @override
  Future<void> deleteUser() =>
      _run(() => _client.functions.invoke('delete-account'));

  static SignInProvider? _providerOf(User user) {
    final names = [
      for (final identity in user.identities ?? const <UserIdentity>[])
        identity.provider,
      user.appMetadata['provider'],
    ];
    for (final name in names) {
      if (name == 'google') return SignInProvider.google;
      if (name == 'apple') return SignInProvider.apple;
    }
    return null;
  }

  static OAuthProvider _oauth(SignInProvider provider) => switch (provider) {
    SignInProvider.google => OAuthProvider.google,
    SignInProvider.apple => OAuthProvider.apple,
  };

  static Future<void> _run(Future<Object?> Function() call) async {
    try {
      await call();
    } on AuthException catch (error) {
      throw AccountException(error.message);
    } on Exception catch (error) {
      throw AccountException('$error');
    }
  }
}
