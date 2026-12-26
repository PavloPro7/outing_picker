/// Who is using the app, and the seam for signing in. Pure Dart: no Flutter
/// and no backend types.
library;

enum SignInProvider { google, apple }

/// The person using the app, as far as the backend knows.
class Account {
  const Account({this.provider, this.email});

  /// Nobody has signed in on this phone. With a backend the profile is
  /// still saved, under a nameless account that only this phone can reach.
  static const guest = Account();

  /// How the user signed in, or null for a guest.
  final SignInProvider? provider;

  /// The address the provider passed on, if any.
  final String? email;

  bool get isSignedIn => provider != null;

  @override
  bool operator ==(Object other) =>
      other is Account && other.provider == provider && other.email == email;

  @override
  int get hashCode => Object.hash(provider, email);
}

/// What happened to the profile when the user signed in.
enum SignInResult {
  /// The sign-in was attached to the account this phone already used, so
  /// the stored profile stays as it is.
  kept,

  /// The app now uses a different account: one the sign-in already had, or
  /// a new one. What is stored there takes over.
  switched,
}

/// The user closed the Google or Apple sheet. Not an error.
class SignInCancelled implements Exception {
  const SignInCancelled();
}

/// Signing in, signing out or deleting the account did not work right now.
/// The same call can be retried.
class AccountException implements Exception {
  const AccountException(this.message);
  final String message;

  @override
  String toString() => 'AccountException: $message';
}

/// Optional sign-in with Google or Apple.
abstract interface class AccountService {
  /// The account right now.
  Account get account;

  /// Fires whenever [account] may have changed.
  Stream<void> get changes;

  /// The sign-in buttons this phone can show. Empty when sign-in is not
  /// set up in this build.
  Set<SignInProvider> get providers;

  /// Opens the provider's sign-in sheet. Throws [SignInCancelled] or
  /// [AccountException].
  Future<SignInResult> signIn(SignInProvider provider);

  /// Back to a guest. The stored profile stays in the account. Throws
  /// [AccountException].
  Future<void> signOut();

  /// Deletes the account on the server with everything stored for it, for
  /// a guest too. Throws [AccountException].
  Future<void> deleteAccount();
}
