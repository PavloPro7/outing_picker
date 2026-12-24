import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:outing_picker/app/app_scope.dart';
import 'package:outing_picker/domain/outing.dart';
import 'package:outing_picker/domain/profile.dart';
import 'package:outing_picker/domain/services.dart';
import 'package:outing_picker/features/home/home_screen.dart';
import 'package:outing_picker/features/picks/pick_card.dart';
import 'package:outing_picker/features/picks/picks_screen.dart';
import 'package:outing_picker/features/plan/plan_screen.dart';
import 'package:outing_picker/features/wheel/wheel_screen.dart';

import 'fakes.dart';

/// Starts on Home with the founder's profile and asks for picks with a
/// budget of 200 euros for two.
Future<TestServices> _openPicks(
  WidgetTester tester, {
  PickService? engine,
}) async {
  final test = TestServices(picks: engine, profile: founderProfile());
  await pumpApp(tester, test);
  await tapVisible(tester, find.text('€200'));
  await tester.tap(byKey('submit-request'));
  await tester.pumpAndSettle();
  return test;
}

Future<void> _reject(WidgetTester tester, String id, RejectReason why) async {
  await scrollToTop(tester);
  await tapVisible(tester, byKey('reject-$id'));
  expect(find.text("What's wrong with it?"), findsOneWidget);
  await tester.tap(byKey('reason-${why.name}'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'a pick card shows what, why, the price, the fit and the source',
    (tester) async {
      await _openPicks(tester);

      final card = find.byType(PickCard).first;
      Finder inCard(String text) =>
          find.descendant(of: card, matching: find.textContaining(text));
      expect(inCard('Karts inside a video game'), findsOneWidget);
      expect(inCard('Surprise pick'), findsOneWidget);
      expect(inCard('BattleKart Köln'), findsOneWidget);
      expect(inCard('Because you said: games and tech'), findsOneWidget);
      expect(inCard('About €72–128 for two'), findsOneWidget);
      // The copy never promises the total: it is an estimate.
      expect(inCard('Estimated to fit your budget'), findsOneWidget);
      expect(inCard('Source: Demo data'), findsOneWidget);
      expect(find.text('Köln · Sat, Dec 12 · up to €200'), findsOneWidget);
    },
  );

  testWidgets(
    '"not for me" removes the card; with one left there is no wheel',
    (tester) async {
      final engine = FakePickService([
        pickSet(['a', 'b', 'c']),
      ]);
      final test = await _openPicks(tester, engine: engine);
      await scrollTo(tester, byKey('spin-offer'));
      expect(byKey('spin-offer'), findsOneWidget);

      await _reject(tester, 'a', RejectReason.tooExpensive);
      expect(byKey('pick-a'), findsNothing);
      await scrollTo(tester, find.text('Prices are estimates.'));
      expect(byKey('spin-offer'), findsOneWidget); // two picks: still offered

      await _reject(tester, 'b', RejectReason.tooFar);
      await scrollTo(tester, find.text('Prices are estimates.'));
      expect(byKey('pick-c'), findsOneWidget);
      expect(byKey('spin-offer'), findsNothing); // one pick: nothing to spin

      expect(test.analytics.count(Events.pickRejected), 2);
      final profile = await test.profiles.load();
      expect(profile.has(SignalKeys.priceSensitive, SignalKeys.yes), isTrue);
      expect(profile.has(SignalKeys.nearOnly, SignalKeys.yes), isTrue);
    },
  );

  testWidgets('closing the reason sheet keeps the card', (tester) async {
    final engine = FakePickService([
      pickSet(['a', 'b', 'c']),
    ]);
    final test = await _openPicks(tester, engine: engine);

    await tapVisible(tester, byKey('reject-a'));
    await tester.tapAt(const Offset(195, 60)); // outside the sheet
    await tester.pumpAndSettle();

    expect(byKey('pick-a'), findsOneWidget);
    expect(test.analytics.count(Events.pickRejected), 0);
  });

  testWidgets('all turned down: new picks, then a question, then the end', (
    tester,
  ) async {
    final engine = FakePickService([
      pickSet(['a']),
      pickSet(['b']),
      pickSet(['c']),
    ]);
    final test = await _openPicks(tester, engine: engine);

    await _reject(tester, 'a', RejectReason.notMyThing);
    // New picks came by themselves.
    expect(byKey('pick-b'), findsOneWidget);

    await _reject(tester, 'b', RejectReason.notMyThing);
    // The second time a question comes first.
    expect(
      find.text('One question first, so the next picks fit better.'),
      findsOneWidget,
    );
    expect(find.text('What spoils a day out for you?'), findsOneWidget);
    await tapVisible(tester, byKey('option-dealbreaker-museums'));
    await tapVisible(tester, byKey('follow-up-continue'));
    expect(byKey('pick-c'), findsOneWidget);
    expect(
      (await test.profiles.load()).has(SignalKeys.dealbreaker, 'museums'),
      isTrue,
    );

    await _reject(tester, 'c', RejectReason.notMyThing);
    // The next question, skipped this time. The fake has nothing more.
    await tapVisible(tester, byKey('follow-up-skip'));
    expect(find.text("You've seen everything I have"), findsOneWidget);
    await tester.tap(find.text('Change the request'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('an outage shows an error that keeps the request; retry works', (
    tester,
  ) async {
    final engine = FakePickService([
      pickSet(['a', 'b', 'c']),
    ])..shouldThrow = true;
    final test = await _openPicks(tester, engine: engine);

    expect(find.text("That didn't work"), findsOneWidget);
    expect(
      find.text("The picks couldn't be loaded. Your request is still here."),
      findsOneWidget,
    );
    expect(find.byType(PickCard), findsNothing);

    engine.shouldThrow = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(byKey('pick-a'), findsOneWidget);
    expect(test.analytics.count(Events.picksFailed), 1);
    expect(engine.queries.last.request.city, 'Köln');
  });

  testWidgets('an unknown city offers the demo city', (tester) async {
    final test = TestServices(profile: founderProfile());
    await pumpApp(tester, test);
    await tester.enterText(byKey('city-field'), 'Lüdenscheid');
    await tester.pumpAndSettle();
    await tester.tap(byKey('submit-request'));
    await tester.pumpAndSettle();

    expect(find.text("The demo doesn't know Lüdenscheid yet"), findsOneWidget);
    expect(test.analytics.count(Events.picksEmpty), 1);

    await tester.tap(find.text('Use Köln'));
    await tester.pumpAndSettle();
    expect(shownPickIds(test), hasLength(3));
    expect(find.byType(PickCard), findsWidgets);
  });

  testWidgets('a budget that is too low says so and leads back', (
    tester,
  ) async {
    final test = TestServices(profile: founderProfile());
    await pumpApp(tester, test);
    await tapVisible(tester, find.text('Other'));
    await tester.enterText(byKey('budget-field'), '5');
    await tester.pumpAndSettle();
    await tester.tap(byKey('submit-request'));
    await tester.pumpAndSettle();

    expect(find.text('Nothing fits this budget'), findsOneWidget);
    expect(find.text('Try a higher budget or fewer stops.'), findsOneWidget);

    await tester.tap(find.text('Change the request'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    // The form still holds what was typed.
    expect(
      tester.widget<TextField>(byKey('budget-field')).controller!.text,
      '5',
    );
  });

  testWidgets('no request is sent without a city or a budget', (tester) async {
    final test = TestServices(profile: founderProfile());
    await pumpApp(tester, test);

    await tester.enterText(byKey('city-field'), '  ');
    await tester.tap(byKey('submit-request'));
    await tester.pumpAndSettle();
    expect(find.text('Type a city first.'), findsOneWidget);

    await tester.enterText(byKey('city-field'), 'Köln');
    await tapVisible(tester, find.text('Other'));
    await tester.tap(byKey('submit-request'));
    await tester.pumpAndSettle();
    expect(find.text('Type a budget first.'), findsOneWidget);

    expect(find.byType(PicksScreen), findsNothing);
    expect(test.analytics.count(Events.picksRequested), 0);
  });

  testWidgets('a picked date that is over falls back to today', (tester) async {
    final test = TestServices(profile: founderProfile());
    await pumpApp(tester, test);

    await tester.tap(byKey('day-pick'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('20')); // 20 December 2026
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Sunday, December 20, 2026'), findsOneWidget);

    // A month later that day is over.
    test.clock.advance(const Duration(days: 30));
    AppScope.read(tester.element(find.byType(HomeScreen))).clockMoved();
    await tester.pumpAndSettle();
    expect(find.text('Friday, January 8, 2027'), findsOneWidget);

    // Opening the date picker again must not trip over the old date.
    await tester.tap(byKey('day-pick'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('OK'), findsOneWidget);
  });

  testWidgets('leaving while the picks load does no harm', (tester) async {
    final engine = FakePickService([
      pickSet(['a', 'b', 'c']),
    ])..gate = Completer<void>();
    final test = TestServices(picks: engine, profile: founderProfile());
    await pumpApp(tester, test);

    await tester.tap(byKey('submit-request'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Picking for you…'), findsOneWidget);
    expect(find.text('Finding places'), findsOneWidget);

    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(PicksScreen), findsNothing);

    engine.gate!.complete(); // the answer arrives after the screen closed
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(test.analytics.count(Events.picksShown), 0);
  });

  testWidgets('the wheel picks one, and "Choose" turns it into the plan', (
    tester,
  ) async {
    final test = await _openPicks(tester);
    final shown = shownPickIds(test);

    await tapVisible(tester, byKey('spin-offer'));
    expect(find.byType(WheelScreen), findsOneWidget);
    expect(find.text('Every pick has the same chance.'), findsOneWidget);
    expect(byKey('wheel-result'), findsNothing);

    await tester.tap(byKey('wheel-spin'));
    await tester.pumpAndSettle();
    expect(byKey('wheel-result'), findsOneWidget);
    expect(test.analytics.count(Events.wheelSpun), 1);

    // Spinning again is allowed and counted.
    await tapVisible(tester, byKey('wheel-again'));
    expect(test.analytics.count(Events.wheelSpun), 2);
    final landed =
        test.analytics.events
                .lastWhere((e) => e.name == Events.wheelSpun)
                .props['pick']
            as String;
    expect(shown, contains(landed));

    await tapVisible(tester, byKey('wheel-choose'));
    expect(find.byType(PlanScreen), findsOneWidget);
    expect(find.text('Chosen by the wheel'), findsOneWidget);
    final chosen = test.analytics.events.lastWhere(
      (e) => e.name == Events.pickChosen,
    );
    expect(chosen.props['pick'], landed);
    expect(chosen.props['by'], 'wheel');
    expect(chosen.props['position'], shown.indexOf(landed));
    // Back from the plan leads home, not back to the wheel.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('leaving the wheel without choosing changes nothing', (
    tester,
  ) async {
    final test = await _openPicks(tester);
    await tapVisible(tester, byKey('spin-offer'));
    await tester.tap(byKey('wheel-spin'));
    await tester.pumpAndSettle();

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.byType(PicksScreen), findsOneWidget);
    expect(test.analytics.count(Events.pickChosen), 0);
    expect(await test.outings.load(), isEmpty);
  });
}
