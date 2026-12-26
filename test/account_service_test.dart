import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:outing_picker/data/account/backend_account_service.dart';
import 'package:outing_picker/domain/account.dart';

/// Stands in for the backend's sign-in and records every call.
class FakeAuthGateway implements AuthGateway {
  final calls = <String>[];
  final _changes = StreamController<void>.broadcast(sync: true);

  BackendUser? current;
  bool identityInUse = false;
  bool failLink = false;
  bool failSignIn = false;

  /// When set, a guest session starts only after the test completes it.
  Completer<void>? guestGate;

  @override
  BackendUser? get user => current;

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<void> signInAnonymously() async {
    calls.add('guest');
    await guestGate?.future;
    current = const BackendUser(isAnonymous: true);
    _changes.add(null);
  }

  @override
  Future<void> link(SignInProvider provider, IdentityToken token) async {
    calls.add('link ${provider.name} ${token.idToken}');
    if (identityInUse) throw const IdentityInUse();
    if (failLink) throw const AccountException('fake outage');
    current = BackendUser(
      isAnonymous: false,
      provider: provider,
      email: 'new@example.com',
    );
    _changes.add(null);
  }

  @override
  Future<void> signIn(SignInProvider provider, IdentityToken token) async {
    calls.add('signIn ${provider.name} ${token.idToken}');
    if (failSignIn) throw const AccountException('fake outage');
    current = BackendUser(
      isAnonymous: false,
      provider: provider,
      email: 'old@example.com',
    );
    _changes.add(null);
  }

  @override
  Future<void> signOut() async {
    calls.add('signOut');
    current = null;
    _changes.add(null);
  }

  @override
  Future<void> deleteUser() async {
    calls.add('delete');
  }
}

/// Hands out numbered tokens instead of opening a sign-in sheet.
class FakeTokens implements IdentityTokenSource {
  @override
  Set<SignInProvider> providers = {SignInProvider.google, SignInProvider.apple};

  Exception? error;
  int handedOut = 0;

  @override
  Future<IdentityToken> token(SignInProvider provider) async {
    final error = this.error;
    if (error != null) throw error;
    return IdentityToken('token${++handedOut}', nonce: 'nonce');
  }
}

void main() {
  late FakeAuthGateway auth;
  late FakeTokens tokens;
  late BackendAccountService service;

  setUp(() {
    auth = FakeAuthGateway();
    tokens = FakeTokens();
    service = BackendAccountService(auth: auth, tokens: tokens);
  });

  test('without a session, and as a guest, nobody is signed in', () async {
    expect(service.account, Account.guest);

    await service.ensureSession();

    expect(auth.calls, ['guest']);
    expect(service.account, Account.guest);
    expect(service.account.isSignedIn, isFalse);
  });

  test('a session that exists is left alone', () async {
    await service.ensureSession();
    await service.ensureSession();

    expect(auth.calls, ['guest']);
  });

  test('two callers at once still create only one guest', () async {
    auth.guestGate = Completer<void>();

    final first = service.ensureSession();
    final second = service.ensureSession();
    auth.guestGate!.complete();
    await Future.wait([first, second]);

    expect(auth.calls, ['guest']);
  });

  test('a guest session that fails to start can be tried again', () async {
    auth.guestGate = Completer<void>()
      ..completeError(const AccountException('offline'));
    await expectLater(
      service.ensureSession(),
      throwsA(isA<AccountException>()),
    );

    auth.guestGate = null;
    await service.ensureSession();

    expect(auth.calls, ['guest', 'guest']);
    expect(auth.current, isNotNull);
  });

  test('a guest who signs in keeps the same account', () async {
    await service.ensureSession();

    final result = await service.signIn(SignInProvider.google);

    expect(result, SignInResult.kept);
    expect(auth.calls, ['guest', 'link google token1']);
    expect(
      service.account,
      const Account(provider: SignInProvider.google, email: 'new@example.com'),
    );
    expect(service.account.isSignedIn, isTrue);
  });

  test('a sign-in that already has an account switches to it', () async {
    await service.ensureSession();
    auth.identityInUse = true;

    final result = await service.signIn(SignInProvider.apple);

    expect(result, SignInResult.switched);
    expect(auth.calls, ['guest', 'link apple token1', 'signIn apple token1']);
    expect(service.account.email, 'old@example.com');
  });

  test(
    'after "already has an account" the next try signs in directly',
    () async {
      await service.ensureSession();
      auth.identityInUse = true;
      auth.failSignIn = true;
      await expectLater(
        service.signIn(SignInProvider.google),
        throwsA(isA<AccountException>()),
      );
      expect(service.account, Account.guest);

      auth.failSignIn = false;
      final result = await service.signIn(SignInProvider.google);

      expect(result, SignInResult.switched);
      expect(auth.calls, [
        'guest',
        'link google token1',
        'signIn google token1',
        'signIn google token2',
      ]);
    },
  );

  test(
    'without any session the sign-in goes straight to the account',
    () async {
      final result = await service.signIn(SignInProvider.google);

      expect(result, SignInResult.switched);
      expect(auth.calls, ['signIn google token1']);
    },
  );

  test('closing the sign-in sheet changes nothing', () async {
    await service.ensureSession();
    tokens.error = const SignInCancelled();

    await expectLater(
      service.signIn(SignInProvider.google),
      throwsA(isA<SignInCancelled>()),
    );

    expect(auth.calls, ['guest']);
    expect(service.account, Account.guest);
  });

  test('a failed attach is reported and does not switch accounts', () async {
    await service.ensureSession();
    auth.failLink = true;

    await expectLater(
      service.signIn(SignInProvider.google),
      throwsA(isA<AccountException>()),
    );

    expect(auth.calls, ['guest', 'link google token1']);
    expect(service.account, Account.guest);
  });

  test('signing out leaves a guest', () async {
    await service.ensureSession();
    await service.signIn(SignInProvider.google);

    await service.signOut();

    expect(service.account, Account.guest);
    expect(auth.calls.last, 'signOut');
  });

  test(
    'deleting the account deletes the user, then drops the session',
    () async {
      await service.ensureSession();

      await service.deleteAccount();

      expect(auth.calls, ['guest', 'delete', 'signOut']);
      expect(auth.current, isNull);
    },
  );

  test('with no session there is no account to delete', () async {
    await service.deleteAccount();

    expect(auth.calls, isEmpty);
  });

  test('offers the buttons the phone supports and passes changes on', () async {
    tokens.providers = {SignInProvider.google};
    var changes = 0;
    final listening = service.changes.listen((_) => changes++);

    await service.ensureSession();
    await service.signIn(SignInProvider.google);

    expect(service.providers, {SignInProvider.google});
    expect(changes, 2);
    await listening.cancel();
  });
}
