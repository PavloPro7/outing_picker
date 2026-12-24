import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:outing_picker/domain/profile.dart';
import 'package:outing_picker/domain/quiz.dart';
import 'package:outing_picker/domain/services.dart';
import 'package:outing_picker/features/home/home_screen.dart';
import 'package:outing_picker/features/plan/plan_screen.dart';
import 'package:outing_picker/features/welcome/welcome_screen.dart';

import 'fakes.dart';

void main() {
  testWidgets(
    'the whole loop: welcome, quiz, picks, plan, check-in, next picks',
    (tester) async {
      final test = TestServices();
      await pumpApp(tester, test);

      // A new user starts on Welcome and is told this is demo data.
      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(find.text('Three outings picked for you.'), findsOneWidget);
      expect(find.text('Demo data: real places, example prices.'), findsOne);

      await tester.tap(byKey('welcome-start'));
      await tester.pumpAndSettle();
      expect(find.text('Question 1 of 8'), findsOneWidget);
      await answerWholeQuiz(tester);

      // Home, with the request filled in: Köln, this weekend, two stops.
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(
        tester.widget<TextField>(byKey('city-field')).controller!.text,
        'Köln',
      );
      expect(find.text('Saturday, December 12, 2026'), findsOneWidget);
      expect(test.analytics.count(Events.quizCompleted), 1);

      await tester.tap(byKey('submit-request'));
      await tester.pumpAndSettle();
      final first = shownPickIds(test);
      expect(first, hasLength(3));
      expect(find.text('Your three picks'), findsOneWidget);
      expect(find.textContaining('Because you said:'), findsWidgets);

      await tapVisible(tester, byKey('choose-${first.first}'));
      expect(find.byType(PlanScreen), findsOneWidget);
      await scrollTo(tester, find.textContaining('Prices are estimates.'));
      final chosen = test.analytics.events.lastWhere(
        (e) => e.name == Events.pickChosen,
      );
      expect(chosen.props['pick'], first.first);
      expect(chosen.props['by'], 'tap');
      expect(chosen.props['position'], 0);

      await tester.tap(byKey('plan-done'));
      await tester.pumpAndSettle();
      // Home now shows the plan, and no check-in yet.
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Open plan'), findsOneWidget);
      expect(byKey('open-checkin'), findsNothing);

      // The demo jumps to the morning after the outing.
      await tester.tap(byKey('demo-day-jump'));
      await tester.pumpAndSettle();
      expect(test.clock.now(), DateTime(2026, 12, 13, 9));
      expect(byKey('open-checkin'), findsOneWidget);
      expect(find.text('Open plan'), findsNothing);

      await tester.tap(byKey('open-checkin'));
      await tester.pumpAndSettle();
      // Saving needs an answer first.
      expect(tester.widget<FilledButton>(byKey('checkin-save')).enabled, false);
      await tester.tap(byKey('went-yes'));
      await tester.pumpAndSettle();
      await tester.tap(byKey('star-5'));
      await tester.pumpAndSettle();
      await tester.enterText(byKey('spent-field'), '58');
      await tester.tap(byKey('checkin-save'));
      await tester.pumpAndSettle();

      expect(find.text('Thanks. Your profile is updated.'), findsOneWidget);
      expect(find.text('Noted: more like this.'), findsOneWidget);
      expect(test.analytics.count(Events.checkinAnswered), 1);
      expect(test.analytics.count(Events.outingWent), 1);
      final saved = (await test.outings.load()).single;
      expect(saved.report!.rating, 5);
      expect(saved.report!.spentEur, 58);
      final profile = await test.profiles.load();
      expect(profile.values(SignalKeys.beenThere), hasLength(1));

      // "Next three picks" leads back to the request, with nothing waiting.
      await tester.tap(find.text('Next three picks'));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(byKey('open-checkin'), findsNothing);

      // The place the user has just been to is not offered again.
      await tester.tap(byKey('submit-request'));
      await tester.pumpAndSettle();
      expect(shownPickIds(test), isNot(contains(first.first)));
    },
  );

  testWidgets('skipping every question still leads to three honest picks', (
    tester,
  ) async {
    final test = TestServices();
    await pumpApp(tester, test);
    await tester.tap(byKey('welcome-start'));
    await tester.pumpAndSettle();

    for (var i = 0; i < quizQuestions.length; i++) {
      await tester.tap(byKey('quiz-skip'));
      await tester.pumpAndSettle();
    }

    // Home, not Welcome again, although nothing is known about the user.
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(test.analytics.count(Events.quizSkipped), quizQuestions.length);
    expect(
      [
        for (final e in test.analytics.events)
          if (e.name == Events.quizSkipped) e.props['number'],
      ],
      [1, 2, 3, 4, 5, 6, 7, 8],
    );

    await tester.tap(byKey('submit-request'));
    await tester.pumpAndSettle();
    expect(shownPickIds(test), hasLength(3));
    expect(find.textContaining('No answers from you yet'), findsWidgets);
    expect(find.textContaining('Because you said'), findsNothing);
  });

  testWidgets('leaving the quiz half way keeps the answers given so far', (
    tester,
  ) async {
    final test = TestServices();
    await pumpApp(tester, test);
    await tester.tap(byKey('welcome-start'));
    await tester.pumpAndSettle();

    await tester.tap(byKey('option-interest-games_tech'));
    await tester.pumpAndSettle();
    await tester.tap(byKey('quiz-continue'));
    await tester.pumpAndSettle();
    expect(find.text('Question 2 of 8'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    final profile = await test.profiles.load();
    expect(profile.values(SignalKeys.interest), [Interests.gamesTech]);

    // The profile page offers the rest, and the quiz goes on where it was.
    await tester.tap(byKey('open-profile'));
    await tester.pumpAndSettle();
    expect(find.text('7 more questions make the picks better'), findsOne);
    await tapVisible(tester, byKey('profile-quiz'));
    expect(find.text('Question 1 of 7'), findsOneWidget);
    expect(find.text('What spoils a day out for you?'), findsOneWidget);
  });

  testWidgets('a storage outage on start can be retried', (tester) async {
    final profiles = _FailingLoad();
    final test = TestServices(profiles: profiles);
    await pumpApp(tester, test);
    expect(find.text("Couldn't load your data"), findsOneWidget);

    profiles.shouldThrow = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byType(WelcomeScreen), findsOneWidget);
  });
}

class _FailingLoad extends FailingProfileRepository {
  _FailingLoad() {
    shouldThrow = true;
  }

  @override
  Future<Profile> load() async {
    if (shouldThrow) throw const StorageException('fake outage');
    return super.load();
  }
}
