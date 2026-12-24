import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:outing_picker/domain/outing.dart';
import 'package:outing_picker/domain/quiz.dart';
import 'package:outing_picker/features/checkin/checkin_screen.dart';
import 'package:outing_picker/features/home/home_screen.dart';
import 'package:outing_picker/features/plan/plan_screen.dart';
import 'package:outing_picker/features/profile/profile_screen.dart';
import 'package:outing_picker/features/settings/settings_screen.dart';
import 'package:outing_picker/features/wheel/wheel_screen.dart';
import 'package:outing_picker/l10n/app_strings.dart';

import 'fakes.dart';

/// The whole app on a small phone (320 by 640) with the text 30% larger,
/// in every language. The test font is wider than a real one, so a layout
/// that holds here holds on a phone. Any overflow fails the test.
void main() {
  for (final language in supportedLanguageCodes) {
    testWidgets('every screen fits a small phone with large text: $language', (
      tester,
    ) async {
      final s = stringsFor(language);
      final test = TestServices();
      await pumpApp(
        tester,
        test,
        size: const Size(320, 640),
        locale: Locale(language),
        textScale: 1.3,
      );

      // ---- Welcome
      expect(find.text(s.welcomeTitle), findsOneWidget);
      await scrollTo(tester, find.text(s.demoBanner));
      await tester.tap(byKey('welcome-start'));
      await tester.pumpAndSettle();

      // ---- Quiz: every question read to its last answer, then answered.
      for (final question in quizQuestions) {
        expect(find.text(s.question(question.id)), findsOneWidget);
        await scrollTo(
          tester,
          byKey('option-${question.id}-${question.options.last}'),
        );
        await scrollToTop(tester);
        await tapVisible(
          tester,
          byKey('option-${question.id}-${question.options.first}'),
        );
        if (question.multi) {
          await tester.tap(byKey('quiz-continue'));
          await tester.pumpAndSettle();
        }
      }

      // ---- Home: the whole form, with the people stepper showing.
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text(s.requestHeadline), findsOneWidget);
      await tapVisible(tester, find.text(s.money(200)));
      await tapVisible(tester, find.text(s.requestBudgetOther));
      await scrollTo(tester, byKey('budget-field'));
      await tapVisible(tester, find.text(s.money(200)));
      await tapVisible(tester, find.text(s.party(Party.family)));
      await scrollTo(tester, find.text(s.people(4)));
      await tapVisible(tester, find.text(s.party(Party.partner)));
      await tapVisible(tester, find.widgetWithText(ChoiceChip, '3'));
      await scrollTo(tester, find.text(s.stopsHint(3)));

      // ---- An unknown city: the empty state and its way out.
      await scrollToTop(tester);
      await tester.enterText(byKey('city-field'), 'Lüdenscheid');
      await tester.pumpAndSettle();
      await tester.tap(byKey('submit-request'));
      await tester.pumpAndSettle();
      expect(
        find.text(s.emptyTitle(PicksEmptyReason.unknownCity, 'Lüdenscheid')),
        findsOneWidget,
      );
      await scrollTo(tester, find.text(s.emptyChangeRequest));
      await tapVisible(tester, find.text(s.emptyUseDemoCity));

      // ---- Picks: all three cards, to the note at the very end.
      expect(find.text(s.picksTitle), findsOneWidget);
      final shown = shownPickIds(test);
      expect(shown, hasLength(3));
      for (final id in shown) {
        await scrollTo(tester, byKey('choose-$id'));
        await scrollTo(tester, byKey('reject-$id'));
      }
      await scrollTo(tester, find.text(s.estimateNote));

      // ---- "Not for me": the reason sheet, then one card less.
      await scrollToTop(tester);
      await tapVisible(tester, byKey('reject-${shown.last}'));
      expect(find.text(s.rejectTitle), findsOneWidget);
      await tester.tap(byKey('reason-${RejectReason.beenThere.name}'));
      await tester.pumpAndSettle();
      expect(byKey('pick-${shown.last}'), findsNothing);

      // ---- The wheel: spin, see the result, choose it.
      await tapVisible(tester, byKey('spin-offer'));
      expect(find.byType(WheelScreen), findsOneWidget);
      await tester.tap(byKey('wheel-spin'));
      await tester.pumpAndSettle();
      await scrollTo(tester, byKey('wheel-again'));
      await tapVisible(tester, byKey('wheel-choose'));

      // ---- The plan, read to the end.
      expect(find.byType(PlanScreen), findsOneWidget);
      expect(find.text(s.planByWheel), findsOneWidget);
      await scrollTo(tester, find.text(s.planBudget));
      await scrollTo(tester, find.text(s.planCheckHours));
      await scrollTo(tester, byKey('plan-share'));
      await scrollTo(tester, find.text(s.planAfter));
      await scrollTo(tester, find.textContaining(s.sourceLabel));

      // ---- The day after: Home leads with the check-in.
      await tapVisible(tester, byKey('demo-day-jump'));
      expect(find.byType(HomeScreen), findsOneWidget);
      await tester.tap(byKey('open-checkin'));
      await tester.pumpAndSettle();
      expect(find.byType(CheckinScreen), findsOneWidget);
      await tapVisible(tester, byKey('went-no'));
      for (final reason in NotGoneReason.values) {
        await scrollTo(tester, byKey('not-gone-${reason.name}'));
      }
      await scrollToTop(tester);
      await tapVisible(tester, byKey('went-yes'));
      await tapVisible(tester, byKey('star-5'));
      await scrollTo(tester, byKey('spent-field'));
      await tester.tap(byKey('checkin-save'));
      await tester.pumpAndSettle();
      expect(find.text(s.checkinThanksWent), findsOneWidget);
      await tapVisible(tester, find.text(s.checkinNext));

      // ---- Profile: every sentence, the dialog, the note at the end.
      await tester.tap(byKey('open-profile'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.text(s.profileIntro), findsOneWidget);
      await tapVisible(tester, byKey('edit-interest'));
      await tester.enterText(
        byKey('sentence-field'),
        'Am liebsten alles, was mit Spielen und Technik zu tun hat.',
      );
      await tester.tap(byKey('sentence-save'));
      await tester.pumpAndSettle();
      await scrollTo(tester, byKey('profile-add'));
      await scrollTo(tester, find.text(s.profileDemoNote));
      await goBack(tester);

      // ---- Settings: all of it, and the confirm dialog.
      await tester.tap(byKey('open-settings'));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
      await scrollTo(tester, find.text(s.privacyBodyDemo));
      await scrollTo(tester, find.text(s.creditsBodyDemo));
      await tapVisible(tester, byKey('demo-fail-next'));
      await scrollTo(tester, find.text(s.settingsEvents));
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -6000));
      await tester.pumpAndSettle();
      await scrollToTop(tester);
      await tapVisible(tester, byKey('delete-data'));
      expect(find.text(s.deleteConfirmTitle), findsOneWidget);
      await tester.tap(find.text(s.cancel));
      await tester.pumpAndSettle();
      await goBack(tester);

      // ---- The error state (switched on above), then the retry.
      await tester.tap(byKey('submit-request'));
      await tester.pumpAndSettle();
      expect(find.text(s.failedTitle), findsOneWidget);
      await scrollTo(tester, find.text(s.failedBody));
      await tapVisible(tester, find.text(s.retry));
      expect(find.text(s.picksTitle), findsOneWidget);
    });
  }
}
