import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:outing_picker/app/app.dart';
import 'package:outing_picker/app/app_services.dart';
import 'package:outing_picker/data/demo/demo_pick_service.dart';
import 'package:outing_picker/data/demo/demo_place_source.dart';
import 'package:outing_picker/data/demo/seasonal_weather_source.dart';
import 'package:outing_picker/data/memory/in_memory_analytics.dart';
import 'package:outing_picker/data/memory/in_memory_repositories.dart';
import 'package:outing_picker/domain/account.dart';
import 'package:outing_picker/domain/outing.dart';
import 'package:outing_picker/domain/profile.dart';
import 'package:outing_picker/domain/quiz.dart';
import 'package:outing_picker/domain/services.dart';

/// A Wednesday morning. "This weekend" is then Saturday 12 December 2026,
/// while the Christmas markets of the demo catalog are open.
final wednesday = DateTime(2026, 12, 9, 10);
final saturday = DateTime(2026, 12, 12);

/// Test-only clock: stands still until a test moves it.
class ManualClock implements AdjustableClock {
  ManualClock([DateTime? start]) : _now = start ?? wednesday;

  DateTime _now;

  @override
  DateTime now() => _now;

  @override
  void advance(Duration by) => _now = _now.add(by);
}

/// Test-only engine: scripted answers, can fail, can be held back.
class FakePickService implements PickService {
  FakePickService([List<PickSet>? script]) : _script = [...?script];

  final List<PickSet> _script;
  final List<PickQuery> queries = [];
  bool shouldThrow = false;

  /// When set, every call waits until the test completes it.
  Completer<void>? gate;

  @override
  Future<PickSet> picks(PickQuery query) async {
    queries.add(query);
    await gate?.future;
    if (shouldThrow) throw const PicksUnavailableException('fake outage');
    if (_script.isNotEmpty) return _script.removeAt(0);
    return const PickSet.empty(
      PicksEmptyReason.nothingLeft,
      languageCode: 'en',
    );
  }
}

/// Test-only sign-in: no sheet and no network. A test sets what the next
/// sign-in does.
class FakeAccountService implements AccountService {
  FakeAccountService({
    this.providers = const {SignInProvider.google},
    this._account = Account.guest,
  });

  final _changes = StreamController<void>.broadcast(sync: true);
  Account _account;

  @override
  Set<SignInProvider> providers;

  /// What a sign-in that works returns.
  SignInResult nextResult = SignInResult.kept;

  /// Thrown once by the next sign-in: [SignInCancelled] or
  /// [AccountException].
  Exception? nextError;

  /// The address the fake provider passes on.
  String? email = 'pavlo@example.com';

  /// Runs when a sign-in switches to another account, so a test can put
  /// that account's profile into storage first.
  Future<void> Function()? onSwitch;

  bool failSignOut = false;
  bool failDelete = false;
  int deletions = 0;

  @override
  Account get account => _account;

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<SignInResult> signIn(SignInProvider provider) async {
    final error = nextError;
    if (error != null) {
      nextError = null;
      throw error;
    }
    if (nextResult == SignInResult.switched) await onSwitch?.call();
    _account = Account(provider: provider, email: email);
    _changes.add(null);
    return nextResult;
  }

  @override
  Future<void> signOut() async {
    if (failSignOut) throw const AccountException('fake outage');
    _account = Account.guest;
    _changes.add(null);
  }

  @override
  Future<void> deleteAccount() async {
    if (failDelete) throw const AccountException('fake outage');
    deletions++;
    _account = Account.guest;
    _changes.add(null);
  }
}

/// Test-only link opener: remembers the links instead of opening them.
class FakeLinkOpener implements LinkOpener {
  final List<Uri> opened = [];
  bool succeed = true;

  @override
  Future<bool> open(Uri link) async {
    opened.add(link);
    return succeed;
  }
}

/// Test-only storage that can fail on demand.
class FailingProfileRepository extends InMemoryProfileRepository {
  bool shouldThrow = false;

  @override
  Future<void> save(Profile profile) async {
    if (shouldThrow) throw const StorageException('fake outage');
    return super.save(profile);
  }
}

Pick samplePick(
  String id, {
  int minEur = 40,
  int maxEur = 80,
  PickBadge badge = PickBadge.none,
  String? website,
}) => Pick(
  id: id,
  title: 'Pick $id',
  reason: 'Reason $id',
  interests: const [Interests.gamesTech],
  badge: badge,
  credits: const [SourceCredit('Test data')],
  stops: [
    PickStop(
      placeId: 'place-$id',
      name: 'Place $id',
      kind: StopKind.activity,
      description: 'What happens at $id',
      minEur: minEur,
      maxEur: maxEur,
      setting: Setting.indoor,
      startMinutes: 13 * 60,
      websiteUrl: website == null ? null : Uri.parse(website),
      bookAhead: website != null,
    ),
  ],
);

PickSet pickSet(List<String> ids) =>
    PickSet([for (final id in ids) samplePick(id)], languageCode: 'en');

OutingRequest sampleRequest({
  String city = 'Köln',
  DateTime? day,
  int budgetEur = 200,
  int people = 2,
  int stops = 2,
}) => OutingRequest(
  city: city,
  day: day ?? saturday,
  budgetEur: budgetEur,
  party: people == 1 ? Party.alone : Party.partner,
  people: people,
  stops: stops,
);

/// The founder's own answers: games and tech, sport and action.
Profile founderProfile() => const Profile()
    .withAnswer(
      SignalKeys.interest,
      [Interests.gamesTech, Interests.sportAction],
      source: SignalSource.quiz,
      now: wednesday,
    )
    .withAnswer(
      SignalKeys.energy,
      ['full_power'],
      source: SignalSource.quiz,
      now: wednesday,
    );

class TestServices {
  TestServices({
    PickService? picks,
    ProfileRepository? profiles,
    Profile? profile,
    DateTime? now,
    this.accounts,
  }) : clock = ManualClock(now) {
    analytics = InMemoryAnalytics(clock);
    this.profiles =
        profiles ?? InMemoryProfileRepository(profile ?? const Profile());
    services = AppServices(
      profiles: this.profiles,
      outings: outings,
      picks: picks ?? DemoPickService(delay: Duration.zero),
      places: const DemoPlaceSource(),
      weather: const SeasonalWeatherSource(),
      analytics: analytics,
      links: links,
      accounts: accounts,
      clock: clock,
      isDemo: true,
      stepPause: Duration.zero,
    );
  }

  final ManualClock clock;

  /// Null for the app without sign-in.
  final FakeAccountService? accounts;
  final outings = InMemoryOutingRepository();
  final links = FakeLinkOpener();
  late final InMemoryAnalytics analytics;
  late final ProfileRepository profiles;
  late final AppServices services;
}

/// Pumps the whole app on a phone-sized screen.
Future<void> pumpApp(
  WidgetTester tester,
  TestServices test, {
  Size size = const Size(390, 844),
  Locale? locale,
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  if (locale != null) {
    tester.platformDispatcher.localeTestValue = locale;
    tester.platformDispatcher.localesTestValue = [locale];
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  }
  if (textScale != 1) {
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }
  await tester.pumpWidget(OutingPickerApp(services: test.services));
  await tester.pumpAndSettle();
}

/// Scrolls the page until [finder] is on screen. Pages are lazy lists, so
/// what is further up or down does not exist until it is scrolled to: when
/// the widget is not there yet, the search starts again from the top.
Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) await scrollToTop(tester);
  await tester.scrollUntilVisible(
    finder,
    160,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

Future<void> scrollToTop(WidgetTester tester) async {
  await tester.drag(find.byType(Scrollable).first, const Offset(0, 6000));
  await tester.pumpAndSettle();
}

/// Scrolls the page until [finder] is on screen, then taps it.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await scrollTo(tester, finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder byKey(String key) => find.byKey(ValueKey(key));

/// Taps the back arrow of the app bar. Unlike `tester.pageBack()` it does
/// not depend on the English tooltip.
Future<void> goBack(WidgetTester tester) async {
  await tester.tap(find.byType(BackButton));
  await tester.pumpAndSettle();
}

/// Answers the quiz from the question on screen to the last one, always
/// with the first option.
Future<void> answerWholeQuiz(WidgetTester tester) async {
  for (final question in quizQuestions) {
    await tapVisible(
      tester,
      byKey('option-${question.id}-${question.options.first}'),
    );
    if (question.multi) {
      await tester.tap(byKey('quiz-continue'));
      await tester.pumpAndSettle();
    }
  }
}

/// The ids of the picks that were shown last, read from the event log.
List<String> shownPickIds(TestServices test) => [
  ...test.analytics.events
          .lastWhere((e) => e.name == Events.picksShown)
          .props['picks']
      as List,
].cast<String>();
