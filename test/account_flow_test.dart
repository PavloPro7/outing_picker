import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:outing_picker/app/app_state.dart';
import 'package:outing_picker/data/memory/in_memory_repositories.dart';
import 'package:outing_picker/domain/account.dart';
import 'package:outing_picker/domain/outing.dart';
import 'package:outing_picker/domain/profile.dart';
import 'package:outing_picker/domain/services.dart';
import 'package:outing_picker/features/home/home_screen.dart';
import 'package:outing_picker/features/settings/settings_screen.dart';
import 'package:outing_picker/features/welcome/welcome_screen.dart';
import 'package:outing_picker/l10n/app_strings.dart';

import 'fakes.dart';

/// Storage that a test can switch off for reading or for writing.
class FlakyProfiles extends InMemoryProfileRepository {
  FlakyProfiles([super.profile]);

  bool failLoad = false;
  bool failSave = false;

  @override
  Future<Profile> load() async {
    if (failLoad) throw const StorageException('fake outage');
    return super.load();
  }

  @override
  Future<void> save(Profile profile) async {
    if (failSave) throw const StorageException('fake outage');
    return super.save(profile);
  }
}

/// The profile that an account from another phone already holds.
Profile accountProfile() => const Profile().withAnswer(
  SignalKeys.food,
  ['special_places'],
  source: SignalSource.quiz,
  now: wednesday,
);

const signedInWithGoogle = Account(
  provider: SignInProvider.google,
  email: 'pavlo@example.com',
);

void main() {
  group('app state', () {
    Future<(TestServices, AppState)> start({
      Profile? profile,
      FakeAccountService? accounts,
      ProfileRepository? profiles,
    }) async {
      final test = TestServices(
        profile: profile,
        accounts: accounts,
        profiles: profiles,
      );
      final app = AppState(test.services);
      addTearDown(app.dispose);
      await app.load();
      return (test, app);
    }

    test('a build without sign-in has a guest and no buttons', () async {
      final (_, app) = await start(profile: founderProfile());

      expect(app.account, Account.guest);
      expect(app.signInProviders, isEmpty);
      expect(await app.signIn(SignInProvider.google), SignInOutcome.failed);
      expect(await app.signOut(), isFalse);
    });

    test('signing in keeps the profile made as a guest', () async {
      final accounts = FakeAccountService();
      final (test, app) = await start(
        profile: founderProfile(),
        accounts: accounts,
      );
      final before = app.profile;

      final outcome = await app.signIn(SignInProvider.google);

      expect(outcome, SignInOutcome.kept);
      expect(app.account, signedInWithGoogle);
      expect(app.profile, same(before));
      expect((await test.profiles.load()).isEmpty, isFalse);
      expect(test.analytics.lines.last, contains('signed_in'));
      expect(test.analytics.lines.last, contains('google'));
    });

    test('an account that has a profile already shows that one', () async {
      final accounts = FakeAccountService()..nextResult = SignInResult.switched;
      final (test, app) = await start(
        profile: founderProfile(),
        accounts: accounts,
      );
      accounts.onSwitch = () => test.profiles.save(accountProfile());

      final outcome = await app.signIn(SignInProvider.google);

      expect(outcome, SignInOutcome.loaded);
      expect(app.phase, LoadPhase.ready);
      expect(app.profile.has(SignalKeys.food, 'special_places'), isTrue);
      expect(app.profile.values(SignalKeys.interest), isEmpty);
    });

    test('a new account takes over the profile made as a guest', () async {
      final accounts = FakeAccountService()..nextResult = SignInResult.switched;
      final (test, app) = await start(
        profile: founderProfile(),
        accounts: accounts,
      );
      // The account is new: nothing is stored for it yet.
      accounts.onSwitch = () => test.profiles.clear();

      final outcome = await app.signIn(SignInProvider.google);

      expect(outcome, SignInOutcome.kept);
      expect(app.profile.values(SignalKeys.interest), isNotEmpty);
      final stored = await test.profiles.load();
      expect(stored.values(SignalKeys.interest), isNotEmpty);
    });

    test('the guest profile is not lost when the new account cannot be '
        'written yet', () async {
      final accounts = FakeAccountService()..nextResult = SignInResult.switched;
      final profiles = FlakyProfiles(founderProfile());
      final (_, app) = await start(accounts: accounts, profiles: profiles);
      accounts.onSwitch = () async {
        await profiles.clear();
        profiles.failSave = true;
      };

      final outcome = await app.signIn(SignInProvider.google);

      expect(outcome, SignInOutcome.kept);
      expect(app.profile.values(SignalKeys.interest), isNotEmpty);
      expect((await profiles.load()).isEmpty, isTrue);

      // The next change saves all of it.
      profiles.failSave = false;
      expect(await app.skip('crowds'), isTrue);
      expect((await profiles.load()).values(SignalKeys.interest), isNotEmpty);
    });

    test(
      'when the account cannot be read, the start screen offers a retry',
      () async {
        final accounts = FakeAccountService()
          ..nextResult = SignInResult.switched;
        final profiles = FlakyProfiles(founderProfile());
        final (_, app) = await start(accounts: accounts, profiles: profiles);
        accounts.onSwitch = () async {
          await profiles.save(accountProfile());
          profiles.failLoad = true;
        };

        final outcome = await app.signIn(SignInProvider.google);

        expect(outcome, SignInOutcome.loadFailed);
        expect(app.phase, LoadPhase.failed);
        expect(app.account.isSignedIn, isTrue);

        profiles.failLoad = false;
        await app.load();
        expect(app.phase, LoadPhase.ready);
        expect(app.profile.has(SignalKeys.food, 'special_places'), isTrue);
      },
    );

    test('closing the sheet, or a failure, changes nothing', () async {
      final accounts = FakeAccountService();
      final (test, app) = await start(
        profile: founderProfile(),
        accounts: accounts,
      );
      final before = app.profile;

      accounts.nextError = const SignInCancelled();
      expect(await app.signIn(SignInProvider.google), SignInOutcome.cancelled);
      accounts.nextError = const AccountException('fake outage');
      expect(await app.signIn(SignInProvider.google), SignInOutcome.failed);

      expect(app.account, Account.guest);
      expect(app.profile, same(before));
      expect(test.analytics.count(Events.signedIn), 0);
    });

    test('signing out empties this phone, not the account', () async {
      final accounts = FakeAccountService(account: signedInWithGoogle);
      final (test, app) = await start(
        profile: founderProfile(),
        accounts: accounts,
      );
      await app.choose(sampleRequest(), samplePick('karts'), ChosenBy.tap);
      expect(app.outings, isNotEmpty);

      expect(await app.signOut(), isTrue);

      expect(app.account, Account.guest);
      expect(app.profile.isEmpty, isTrue);
      expect(app.outings, isEmpty);
      expect(await test.outings.load(), isEmpty);
      expect((await test.profiles.load()).isEmpty, isFalse);
      expect(test.analytics.count(Events.signedOut), 1);
    });

    test('a failed sign-out changes nothing', () async {
      final accounts = FakeAccountService(account: signedInWithGoogle)
        ..failSignOut = true;
      final (test, app) = await start(
        profile: founderProfile(),
        accounts: accounts,
      );

      expect(await app.signOut(), isFalse);

      expect(app.account, signedInWithGoogle);
      expect(app.profile.isEmpty, isFalse);
      expect(test.analytics.count(Events.signedOut), 0);
    });

    test(
      '"delete my data" deletes the account as well, for a guest too',
      () async {
        for (final account in [signedInWithGoogle, Account.guest]) {
          final accounts = FakeAccountService(account: account);
          final (test, app) = await start(
            profile: founderProfile(),
            accounts: accounts,
          );

          expect(await app.deleteEverything(), isTrue);

          expect(accounts.deletions, 1);
          expect(app.account, Account.guest);
          expect(app.profile.isEmpty, isTrue);
          expect((await test.profiles.load()).isEmpty, isTrue);
        }
      },
    );

    test(
      'when the account cannot be deleted, deleting reports a failure',
      () async {
        final accounts = FakeAccountService(account: signedInWithGoogle)
          ..failDelete = true;
        final (test, app) = await start(
          profile: founderProfile(),
          accounts: accounts,
        );

        expect(await app.deleteEverything(), isFalse);

        expect(accounts.deletions, 0);
        expect(app.account, signedInWithGoogle);
        expect(test.analytics.count(Events.dataDeleted), 0);
      },
    );

    test('screens are told when the account changes', () async {
      final accounts = FakeAccountService();
      final (_, app) = await start(accounts: accounts);
      var told = 0;
      app.addListener(() => told++);

      await accounts.signIn(SignInProvider.google);

      expect(told, 1);
      expect(app.account.isSignedIn, isTrue);
    });
  });

  group('settings', () {
    Future<TestServices> openSettings(
      WidgetTester tester, {
      FakeAccountService? accounts,
      Locale? locale,
      Size size = const Size(390, 844),
      double textScale = 1,
    }) async {
      final test = TestServices(profile: founderProfile(), accounts: accounts);
      await pumpApp(
        tester,
        test,
        locale: locale,
        size: size,
        textScale: textScale,
      );
      await tester.tap(byKey('open-settings'));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
      return test;
    }

    testWidgets('a build without sign-in has no account section', (
      tester,
    ) async {
      await openSettings(tester);

      expect(find.text('Account'), findsNothing);
      expect(byKey('sign-in-google'), findsNothing);
      expect(find.textContaining('Nothing is sent anywhere.'), findsOneWidget);
    });

    testWidgets('a guest on Android is offered Google, and told that the '
        'profile is on the server', (tester) async {
      await openSettings(tester, accounts: FakeAccountService());

      expect(find.text('Account'), findsOneWidget);
      expect(find.textContaining('The app works without it.'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(
        find.descendant(
          of: byKey('sign-in-google'),
          matching: find.byType(SvgPicture),
        ),
        findsOneWidget,
      );
      expect(find.text('Continue with Apple'), findsNothing);
      expect(find.textContaining('Nothing is sent anywhere.'), findsNothing);
      expect(find.textContaining('on our server in the EU'), findsOneWidget);
    });

    testWidgets('on iPhone the Apple button comes first', (tester) async {
      await openSettings(
        tester,
        accounts: FakeAccountService(
          providers: {SignInProvider.google, SignInProvider.apple},
        ),
      );

      final apple = tester.getTopLeft(byKey('sign-in-apple')).dy;
      final google = tester.getTopLeft(byKey('sign-in-google')).dy;
      expect(apple, lessThan(google));
    });

    testWidgets('signing in shows who is signed in', (tester) async {
      final accounts = FakeAccountService();
      await openSettings(tester, accounts: accounts);

      await tapVisible(tester, byKey('sign-in-google'));

      expect(
        find.text('Signed in with Google as pavlo@example.com.'),
        findsOneWidget,
      );
      expect(
        find.text('Signed in. Your profile is now saved in your account.'),
        findsOneWidget,
      );
      expect(byKey('sign-in-google'), findsNothing);
      expect(byKey('sign-out'), findsOneWidget);
      expect(find.byType(SettingsScreen), findsOneWidget);
    });

    testWidgets('an address that Apple hides is simply left out', (
      tester,
    ) async {
      final accounts = FakeAccountService(providers: {SignInProvider.apple})
        ..email = null;
      await openSettings(tester, accounts: accounts);

      await tapVisible(tester, byKey('sign-in-apple'));

      expect(find.text('Signed in with Apple.'), findsOneWidget);
    });

    testWidgets('a failed sign-in says so and keeps the button', (
      tester,
    ) async {
      final accounts = FakeAccountService()
        ..nextError = const AccountException('fake outage');
      await openSettings(tester, accounts: accounts);

      await tapVisible(tester, byKey('sign-in-google'));

      expect(find.text("Couldn't sign in. Try again."), findsOneWidget);
      expect(byKey('sign-in-google'), findsOneWidget);
      expect(byKey('account-status'), findsNothing);
    });

    testWidgets('closing the sign-in sheet says nothing', (tester) async {
      final accounts = FakeAccountService()
        ..nextError = const SignInCancelled();
      await openSettings(tester, accounts: accounts);

      await tapVisible(tester, byKey('sign-in-google'));

      expect(find.byType(SnackBar), findsNothing);
      expect(byKey('sign-in-google'), findsOneWidget);
    });

    testWidgets('an account with a saved profile brings it back and returns '
        'to the start', (tester) async {
      final accounts = FakeAccountService()..nextResult = SignInResult.switched;
      final test = await openSettings(tester, accounts: accounts);
      accounts.onSwitch = () => test.profiles.save(accountProfile());

      await tapVisible(tester, byKey('sign-in-google'));

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(SettingsScreen), findsNothing);
      expect(
        find.text('Signed in. Your saved profile is back.'),
        findsOneWidget,
      );
    });

    testWidgets('signing out goes back to Welcome', (tester) async {
      final accounts = FakeAccountService(account: signedInWithGoogle);
      await openSettings(tester, accounts: accounts);
      expect(byKey('account-status'), findsOneWidget);

      await tapVisible(tester, byKey('sign-out'));

      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(
        find.text('Signed out. Your profile stays in your account.'),
        findsOneWidget,
      );
    });

    testWidgets('a failed sign-out says so and stays signed in', (
      tester,
    ) async {
      final accounts = FakeAccountService(account: signedInWithGoogle)
        ..failSignOut = true;
      await openSettings(tester, accounts: accounts);

      await tapVisible(tester, byKey('sign-out'));

      expect(find.text("Couldn't sign out. Try again."), findsOneWidget);
      expect(byKey('account-status'), findsOneWidget);
    });

    testWidgets('deleting warns a signed-in user that the account goes too', (
      tester,
    ) async {
      final accounts = FakeAccountService(account: signedInWithGoogle);
      await openSettings(tester, accounts: accounts);

      await tapVisible(tester, byKey('delete-data'));
      expect(
        find.textContaining('and your account will be gone'),
        findsOneWidget,
      );
      await tester.tap(byKey('delete-confirm'));
      await tester.pumpAndSettle();

      expect(accounts.deletions, 1);
      expect(find.byType(WelcomeScreen), findsOneWidget);
    });

    testWidgets('a guest is not told about an account when deleting', (
      tester,
    ) async {
      await openSettings(tester, accounts: FakeAccountService());

      await tapVisible(tester, byKey('delete-data'));

      expect(find.textContaining('your account'), findsNothing);
      expect(
        find.textContaining('Your profile and your outings will be gone'),
        findsOneWidget,
      );
    });

    for (final language in supportedLanguageCodes) {
      testWidgets('the account section fits a small phone with large text: '
          '$language', (tester) async {
        final s = stringsFor(language);
        final accounts = FakeAccountService(
          providers: {SignInProvider.google, SignInProvider.apple},
        );
        await openSettings(
          tester,
          accounts: accounts,
          locale: Locale(language),
          size: const Size(320, 640),
          textScale: 1.3,
        );

        // ---- Guest: both buttons and the explanation.
        await scrollTo(tester, find.text(s.settingsAccount));
        await scrollTo(tester, find.text(s.accountGuestBody));
        await scrollTo(tester, find.text(s.continueWith(SignInProvider.apple)));
        await scrollTo(
          tester,
          find.text(s.continueWith(SignInProvider.google)),
        );
        await scrollTo(tester, find.text(s.privacyBodyBackend));

        // ---- Signed in: the status, the note and "Sign out".
        await scrollToTop(tester);
        await tapVisible(tester, byKey('sign-in-google'));
        expect(find.text(s.signInKept), findsOneWidget);
        await scrollTo(
          tester,
          find.text(
            s.accountSignedIn(SignInProvider.google, 'pavlo@example.com'),
          ),
        );
        await scrollTo(tester, find.text(s.accountSignedInBody));
        await scrollTo(tester, find.text(s.signOut));

        // ---- The delete dialog with the longer text.
        await tapVisible(tester, byKey('delete-data'));
        expect(find.text(s.deleteConfirmBodyAccount), findsOneWidget);
        await tester.tap(find.text(s.cancel));
        await tester.pumpAndSettle();

        // ---- Signed out again: the message and Welcome.
        await tapVisible(tester, byKey('sign-out'));
        expect(find.text(s.signedOutDone), findsOneWidget);
        expect(find.byType(WelcomeScreen), findsOneWidget);
      });
    }
  });
}
