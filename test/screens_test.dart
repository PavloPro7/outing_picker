import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:outing_picker/domain/outing.dart';
import 'package:outing_picker/domain/profile.dart';
import 'package:outing_picker/domain/services.dart';
import 'package:outing_picker/features/checkin/checkin_screen.dart';
import 'package:outing_picker/features/home/home_screen.dart';
import 'package:outing_picker/features/plan/plan_screen.dart';
import 'package:outing_picker/features/profile/profile_screen.dart';
import 'package:outing_picker/features/settings/settings_screen.dart';
import 'package:outing_picker/features/welcome/welcome_screen.dart';

import 'fakes.dart';

/// Home with the founder's profile, a 200 euro request sent and the first
/// pick (karts inside a video game) chosen: the plan is on screen.
Future<TestServices> _openPlan(WidgetTester tester) async {
  final test = TestServices(profile: founderProfile());
  await pumpApp(tester, test);
  await tapVisible(tester, find.text('€200'));
  await tester.tap(byKey('submit-request'));
  await tester.pumpAndSettle();
  await tapVisible(tester, byKey('choose-kart_game'));
  expect(find.byType(PlanScreen), findsOneWidget);
  return test;
}

/// Catches what the app copies to the clipboard.
List<String> _catchClipboard(WidgetTester tester) {
  final copied = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add((call.arguments as Map)['text'] as String);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return copied;
}

void main() {
  group('plan', () {
    testWidgets('shows the stops in order with times, prices and the budget', (
      tester,
    ) async {
      final test = await _openPlan(tester);

      expect(find.text('Saturday, December 12, 2026'), findsOneWidget);
      expect(find.text('Karts inside a video game'), findsOneWidget);
      // Food comes before the main stop, because it starts earlier.
      final outing = (await test.outings.load()).single;
      expect(
        [for (final stop in outing.pick.stops) stop.name],
        ['Café Buur', 'BattleKart Köln'],
      );
      await scrollTo(tester, find.text('Café Buur'));
      expect(find.text('11:00'), findsOneWidget);
      await scrollTo(tester, find.text('BattleKart Köln'));
      expect(find.text('13:30'), findsOneWidget);
      await scrollTo(tester, find.text('About €40–80 for two · Book ahead'));

      await scrollTo(tester, find.text('€72–128 of your €200'));
      await scrollTo(
        tester,
        find.text('Estimated to fit your budget. Prices are estimates.'),
      );
      // December in Köln: a seasonal note, clearly not a forecast.
      await scrollTo(tester, find.textContaining('Not a forecast.'));
      await scrollTo(tester, find.textContaining('Times are suggestions.'));
      await scrollTo(tester, find.textContaining('Source: Demo data'));
    });

    testWidgets('the main button opens the site of the place to book', (
      tester,
    ) async {
      final test = await _openPlan(tester);

      await tapVisible(tester, byKey('plan-open-site'));

      expect(find.text('Open the BattleKart Köln website'), findsOneWidget);
      expect(test.links.opened, [
        Uri.parse('https://www.battlekart.com/de/koeln/'),
      ]);
      final event = test.analytics.events.lastWhere(
        (e) => e.name == Events.linkOpened,
      );
      expect(event.props, {'kind': 'website'});
    });

    testWidgets('says so when a link cannot be opened', (tester) async {
      final test = await _openPlan(tester);
      test.links.succeed = false;

      await tapVisible(tester, byKey('plan-open-site'));

      expect(find.text("The link couldn't be opened."), findsOneWidget);
    });

    testWidgets('every stop has a Maps link built from its name and the city', (
      tester,
    ) async {
      final test = await _openPlan(tester);

      await tapVisible(tester, find.text('Open in Maps').first);

      final link = test.links.opened.single;
      expect(link.host, 'www.google.com');
      expect(link.queryParameters['query'], 'Café Buur, Köln');
    });

    testWidgets('"Copy the plan" copies a plain summary', (tester) async {
      final copied = _catchClipboard(tester);
      await _openPlan(tester);

      await tapVisible(tester, byKey('plan-share'));

      expect(
        copied.single,
        '''
Karts inside a video game, Saturday, December 12, 2026
11:00 Café Buur
13:30 BattleKart Köln
About €72–128 for two (estimate)'''
            .trim(),
      );
      expect(find.text('Plan copied.'), findsOneWidget);
    });

    testWidgets('can be opened again from Home until the day is over', (
      tester,
    ) async {
      await _openPlan(tester);
      await tester.tap(byKey('plan-done'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open plan'));
      await tester.pumpAndSettle();

      expect(find.byType(PlanScreen), findsOneWidget);
      expect(find.text('Karts inside a video game'), findsOneWidget);
    });
  });

  group('check-in', () {
    Future<TestServices> openCheckin(WidgetTester tester) async {
      final test = await _openPlan(tester);
      await tapVisible(tester, byKey('demo-day-jump'));
      // Home shows the waiting check-in at the top without any scrolling.
      await tester.tap(byKey('open-checkin'));
      await tester.pumpAndSettle();
      expect(find.byType(CheckinScreen), findsOneWidget);
      return test;
    }

    testWidgets('"no" asks what got in the way and promises nothing', (
      tester,
    ) async {
      final test = await openCheckin(tester);
      expect(
        find.text('Did you do “Karts inside a video game”?'),
        findsOneWidget,
      );

      await tester.tap(byKey('went-no'));
      await tester.pumpAndSettle();
      expect(find.text('What got in the way?'), findsOneWidget);
      expect(byKey('star-1'), findsNothing);
      await tapVisible(tester, byKey('not-gone-weather'));
      await tester.tap(byKey('checkin-save'));
      await tester.pumpAndSettle();

      expect(find.text('No problem. Next time.'), findsOneWidget);
      // Nothing was learned, so the app does not say "profile updated".
      expect(find.text('Thanks. Your profile is updated.'), findsNothing);
      final report = (await test.outings.load()).single.report!;
      expect(report.went, isFalse);
      expect(report.notGoneReason, NotGoneReason.weather);
      expect(
        test.analytics.events
            .lastWhere((e) => e.name == Events.checkinAnswered)
            .props,
        {'went': false, 'reason': 'weather'},
      );
    });

    testWidgets('"yes" needs a rating before it can be saved', (tester) async {
      await openCheckin(tester);

      await tester.tap(byKey('went-yes'));
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(byKey('checkin-save')).enabled, false);

      await tester.tap(byKey('star-2'));
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(byKey('checkin-save')).enabled, true);
      await tester.tap(byKey('checkin-save'));
      await tester.pumpAndSettle();

      expect(find.text('Noted: less like this.'), findsOneWidget);
    });

    testWidgets('offers one more profile question, which is saved at once', (
      tester,
    ) async {
      final test = await openCheckin(tester);

      await tester.tap(byKey('went-no'));
      await tester.pumpAndSettle();
      // The founder has not been asked about deal-breakers yet.
      await scrollTo(tester, find.text('One more question, if you like'));
      await tapVisible(tester, byKey('option-dealbreaker-queues'));
      await tapVisible(tester, find.text('Continue'));

      expect(find.text('One more question, if you like'), findsNothing);
      expect(
        (await test.profiles.load()).has(SignalKeys.dealbreaker, 'queues'),
        isTrue,
      );
    });

    testWidgets('a check-in that is waiting comes first on Home', (
      tester,
    ) async {
      await _openPlan(tester);
      await tapVisible(tester, byKey('demo-day-jump'));

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('How was “Karts inside a video game”?'), findsOneWidget);
      expect(
        tester.getTopLeft(byKey('open-checkin')).dy,
        lessThan(tester.getTopLeft(byKey('city-field')).dy),
      );
    });
  });

  group('profile', () {
    Future<TestServices> openProfile(WidgetTester tester) async {
      final test = TestServices(profile: founderProfile());
      await pumpApp(tester, test);
      await tester.tap(byKey('open-profile'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileScreen), findsOneWidget);
      return test;
    }

    testWidgets('says in plain sentences what the app believes', (
      tester,
    ) async {
      await openProfile(tester);

      expect(
        find.text(
          'On a free day, this pulls you in: games and tech, sport and action.',
        ),
        findsOneWidget,
      );
      expect(find.text('You want days out at full power.'), findsOneWidget);
      expect(find.text('6 more questions make the picks better'), findsOne);
    });

    testWidgets('a sentence can be removed, and the removal undone', (
      tester,
    ) async {
      final test = await openProfile(tester);

      await tester.tap(byKey('remove-energy'));
      await tester.pumpAndSettle();
      expect(find.text('You want days out at full power.'), findsNothing);
      expect((await test.profiles.load()).value(SignalKeys.energy), isNull);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('You want days out at full power.'), findsOneWidget);
      expect(
        (await test.profiles.load()).value(SignalKeys.energy),
        'full_power',
      );
    });

    testWidgets('a sentence can be reworded, and is marked as edited', (
      tester,
    ) async {
      final test = await openProfile(tester);

      await tester.tap(byKey('edit-energy'));
      await tester.pumpAndSettle();
      await tester.enterText(byKey('sentence-field'), 'I like it wild.');
      await tester.tap(byKey('sentence-save'));
      await tester.pumpAndSettle();

      expect(find.text('I like it wild.'), findsOneWidget);
      expect(find.text('You want days out at full power.'), findsNothing);
      expect(find.text('Edited by you'), findsOneWidget);
      final note = (await test.profiles.load()).notes.single;
      expect(note.replacesKey, SignalKeys.energy);
      // The answer itself is kept, so the picks still use it.
      expect(
        (await test.profiles.load()).value(SignalKeys.energy),
        'full_power',
      );
    });

    testWidgets('the user can add a sentence of their own', (tester) async {
      final test = await openProfile(tester);

      await tapVisible(tester, byKey('profile-add'));
      await tester.enterText(byKey('sentence-field'), 'Anything with a view.');
      await tester.tap(byKey('sentence-save'));
      await tester.pumpAndSettle();

      expect(find.text('Anything with a view.'), findsOneWidget);
      expect((await test.profiles.load()).notes.single.replacesKey, isNull);
    });

    testWidgets('an empty sentence is not saved', (tester) async {
      final test = await openProfile(tester);

      await tapVisible(tester, byKey('profile-add'));
      await tester.enterText(byKey('sentence-field'), '   ');
      await tester.tap(byKey('sentence-save'));
      await tester.pumpAndSettle();

      expect((await test.profiles.load()).notes, isEmpty);
    });

    testWidgets('a failed save is said out loud and nothing changes', (
      tester,
    ) async {
      final profiles = FailingProfileRepository();
      await profiles.save(founderProfile());
      final test = TestServices(profiles: profiles);
      await pumpApp(tester, test);
      await tester.tap(byKey('open-profile'));
      await tester.pumpAndSettle();

      profiles.shouldThrow = true;
      await tester.tap(byKey('remove-energy'));
      await tester.pumpAndSettle();

      expect(find.text('You want days out at full power.'), findsOneWidget);
    });
  });

  group('settings', () {
    Future<TestServices> openSettings(WidgetTester tester) async {
      final test = TestServices(profile: founderProfile());
      await pumpApp(tester, test);
      await tester.tap(byKey('open-settings'));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
      return test;
    }

    testWidgets('the language can be switched to German and back', (
      tester,
    ) async {
      await openSettings(tester);
      expect(find.text('Settings'), findsOneWidget);

      await tester.tap(byKey('language-de'));
      await tester.pumpAndSettle();
      expect(find.text('Einstellungen'), findsOneWidget);
      expect(find.text('Settings'), findsNothing);

      await tester.tap(byKey('language-system'));
      await tester.pumpAndSettle();
      expect(find.text('Settings'), findsOneWidget);
    });

    testWidgets('says plainly where the data is and where it comes from', (
      tester,
    ) async {
      await openSettings(tester);

      expect(find.textContaining('Nothing is sent anywhere.'), findsOneWidget);
      await scrollTo(tester, find.textContaining('typed in by hand'));
    });

    testWidgets('"delete my data" asks first, then starts over', (
      tester,
    ) async {
      final test = await openSettings(tester);

      await tapVisible(tester, byKey('delete-data'));
      expect(find.text('Delete everything?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect((await test.profiles.load()).isEmpty, isFalse);

      await tapVisible(tester, byKey('delete-data'));
      await tester.tap(byKey('delete-confirm'));
      await tester.pumpAndSettle();

      expect((await test.profiles.load()).isEmpty, isTrue);
      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(test.analytics.count(Events.dataDeleted), 1);
    });

    testWidgets('the demo switch makes exactly the next request fail', (
      tester,
    ) async {
      final test = await openSettings(tester);

      await tapVisible(tester, byKey('demo-fail-next'));
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(byKey('submit-request'));
      await tester.pumpAndSettle();
      expect(find.text("That didn't work"), findsOneWidget);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(shownPickIds(test), hasLength(3));
    });

    testWidgets('the event log shows what was counted, newest first', (
      tester,
    ) async {
      final test = TestServices(profile: founderProfile());
      await pumpApp(tester, test);
      await tester.tap(byKey('submit-request'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(byKey('open-settings'));
      await tester.pumpAndSettle();

      await scrollTo(tester, find.textContaining('picks_shown'));
      expect(
        tester.getTopLeft(find.textContaining('picks_shown')).dy,
        lessThan(tester.getTopLeft(find.textContaining('picks_requested')).dy),
      );
    });
  });
}
