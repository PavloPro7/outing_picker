/// The rules of optional sign-in, free of any backend package: a guest
/// session first, then Google or Apple attached to it.
library;

import '../../domain/account.dart';

/// A proof of identity from Google or Apple, ready for the backend.
class IdentityToken {
  const IdentityToken(this.idToken, {this.nonce});

  final String idToken;

  /// The raw value whose hash the provider put inside [idToken].
  final String? nonce;
}

/// Gets an [IdentityToken] from the phone's own Google or Apple sheet.
abstract interface class IdentityTokenSource {
  /// The providers that work on this phone in this build.
  Set<SignInProvider> get providers;

  /// Throws [SignInCancelled] or [AccountException].
  Future<IdentityToken> token(SignInProvider provider);
}

/// The user a backend session belongs to.
class BackendUser {
  const BackendUser({required this.isAnonymous, this.provider, this.email});

  final bool isAnonymous;
  final SignInProvider? provider;
  final String? email;
}

/// Thrown by [AuthGateway.link] when the identity already has an account.
class IdentityInUse implements Exception {
  const IdentityInUse();
}

/// What [BackendAccountService] needs from the backend's sign-in. Every
/// method throws [AccountException] when the backend cannot be reached or
/// refuses.
abstract interface class AuthGateway {
  /// Null while there is no session.
  BackendUser? get user;

  /// Fires when [user] may have changed.
  Stream<void> get changes;

  /// Starts a nameless guest session.
  Future<void> signInAnonymously();

  /// Attaches the identity to the current user. Throws [IdentityInUse].
  Future<void> link(SignInProvider provider, IdentityToken token);

  /// Signs in to the identity's account and creates it when it is new.
  Future<void> signIn(SignInProvider provider, IdentityToken token);

  Future<void> signOut();

  /// Deletes the current user on the server.
  Future<void> deleteUser();
}

class BackendAccountService implements AccountService {
  BackendAccountService({required this._auth, required this._tokens});

  final AuthGateway _auth;
  final IdentityTokenSource _tokens;
  Future<void>? _starting;

  /// Providers whose identity is known to have an account already. A
  /// sign-in with one of them no longer tries to attach it to the guest.
  final Set<SignInProvider> _hasAccount = {};

  @override
  Account get account {
    final user = _auth.user;
    if (user == null || user.isAnonymous || user.provider == null) {
      return Account.guest;
    }
    return Account(provider: user.provider, email: user.email);
  }

  @override
  Stream<void> get changes => _auth.changes;

  @override
  Set<SignInProvider> get providers => _tokens.providers;

  /// Makes sure there is a session, a guest one if need be, so that storage
  /// has a user to save for. Throws [AccountException].
  Future<void> ensureSession() async {
    if (_auth.user != null) return;
    // Two callers at once must not create two guests.
    final starting = _starting ??= _auth.signInAnonymously();
    try {
      await starting;
    } finally {
      if (identical(_starting, starting)) _starting = null;
    }
  }

  @override
  Future<SignInResult> signIn(SignInProvider provider) async {
    final token = await _tokens.token(provider);
    final user = _auth.user;
    if (user != null && user.isAnonymous && !_hasAccount.contains(provider)) {
      try {
        await _auth.link(provider, token);
        return SignInResult.kept;
      } on IdentityInUse {
        // Remembered in case the backend refuses the same token a second
        // time: the next tap then signs in straight away.
        _hasAccount.add(provider);
      }
    }
    await _auth.signIn(provider, token);
    return SignInResult.switched;
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> deleteAccount() async {
    if (_auth.user == null) return;
    await _auth.deleteUser();
    // The session belongs to a user that no longer exists.
    await _auth.signOut();
  }
}
