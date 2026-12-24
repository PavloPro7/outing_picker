import 'package:flutter_test/flutter_test.dart';
import 'package:outing_picker/domain/dates.dart';
import 'package:outing_picker/domain/learning.dart';
import 'package:outing_picker/domain/links.dart';
import 'package:outing_picker/domain/outing.dart';
import 'package:outing_picker/domain/profile.dart';
import 'package:outing_picker/domain/quiz.dart';
import 'package:outing_picker/features/profile/profile_sentences.dart';
import 'package:outing_picker/l10n/app_strings.dart';

import 'fakes.dart';

void main() {
  group('profile', () {
    test('a new profile is empty; a skipped question makes it not empty', () {
      expect(const Profile().isEmpty, isTrue);
      expect(const Profile().withQuestionAsked('energy').isEmpty, isFalse);
    });

    test('a new answer replaces the old one for the same question', () {
      final profile = founderProfile().withAnswer(
        SignalKeys.energy,
        ['easy'],
        source: SignalSource.quiz,
        now: wednesday,
      );
      expect(profile.values(SignalKeys.energy), ['easy']);
      expect(profile.values(SignalKeys.interest), hasLength(2));
    });

    test('the next question is the first one not asked yet', () {
      expect(nextUnaskedQuestion(const Profile())!.id, SignalKeys.interest);
      // The founder answered interest and energy; deal-breakers come next.
      expect(nextUnaskedQuestion(founderProfile())!.id, SignalKeys.dealbreaker);
      var all = const Profile();
      for (final question in quizQuestions) {
        all = all.withQuestionAsked(question.id);
      }
      expect(nextUnaskedQuestion(all), isNull);
    });

    test('deal-breakers are within the first three questions', () {
      final position = quizQuestions.indexWhere(
        (q) => q.id == SignalKeys.dealbreaker,
      );
      expect(position, lessThan(3));
    });
  });

  group('learning from "not for me"', () {
    final pick = samplePick('a');

    test('too expensive makes the profile price sensitive', () {
      final next = learnFromRejection(
        founderProfile(),
        pick,
        RejectReason.tooExpensive,
        wednesday,
      );
      expect(next.has(SignalKeys.priceSensitive, SignalKeys.yes), isTrue);
    });

    test('too far keeps later picks near the centre', () {
      final next = learnFromRejection(
        founderProfile(),
        pick,
        RejectReason.tooFar,
        wednesday,
      );
      expect(next.has(SignalKeys.nearOnly, SignalKeys.yes), isTrue);
    });

    test('been there remembers the main place', () {
      final next = learnFromRejection(
        founderProfile(),
        pick,
        RejectReason.beenThere,
        wednesday,
      );
      expect(next.values(SignalKeys.beenThere), ['Place a']);
    });

    test('not my thing weakens the interest, and twice removes it', () {
      final once = learnFromRejection(
        founderProfile(),
        pick,
        RejectReason.notMyThing,
        wednesday,
      );
      expect(once.weight(SignalKeys.interest, Interests.gamesTech), 0.5);
      expect(once.weight(SignalKeys.interest, Interests.sportAction), 1);

      final twice = learnFromRejection(
        once,
        pick,
        RejectReason.notMyThing,
        wednesday,
      );
      expect(twice.weight(SignalKeys.interest, Interests.gamesTech), 0);
      expect(twice.values(SignalKeys.interest), [Interests.sportAction]);

      final again = learnFromRejection(
        twice,
        pick,
        RejectReason.notMyThing,
        wednesday,
      );
      expect(again.weight(SignalKeys.interest, Interests.gamesTech), 0);
    });
  });

  group('learning from the check-in', () {
    final outing = Outing(
      id: 'o',
      request: sampleRequest(),
      pick: samplePick('a'),
      chosenAt: wednesday,
      chosenBy: ChosenBy.tap,
    );
    OutingReport report({required bool went, int? rating}) =>
        OutingReport(went: went, answeredAt: wednesday, rating: rating);

    test('a good outing strengthens what it served', () {
      final next = learnFromReport(
        founderProfile(),
        outing,
        report(went: true, rating: 5),
        wednesday,
      );
      expect(next.weight(SignalKeys.interest, Interests.gamesTech), 1.5);
      expect(next.values(SignalKeys.beenThere), ['Place a']);
    });

    test('a bad outing weakens it', () {
      final next = learnFromReport(
        founderProfile(),
        outing,
        report(went: true, rating: 2),
        wednesday,
      );
      expect(next.weight(SignalKeys.interest, Interests.gamesTech), 0.5);
    });

    test('an average outing only counts as visited', () {
      final next = learnFromReport(
        founderProfile(),
        outing,
        report(went: true, rating: 3),
        wednesday,
      );
      expect(next.weight(SignalKeys.interest, Interests.gamesTech), 1);
      expect(next.values(SignalKeys.beenThere), ['Place a']);
    });

    test('an outing that did not happen teaches nothing', () {
      final before = founderProfile();
      final next = learnFromReport(
        before,
        outing,
        report(went: false),
        wednesday,
      );
      expect(identical(next, before), isTrue);
    });

    test('a weight never grows past the maximum', () {
      var profile = founderProfile();
      for (var i = 0; i < 10; i++) {
        profile = learnFromReport(
          profile,
          outing,
          report(went: true, rating: 5),
          wednesday,
        );
      }
      expect(
        profile.weight(SignalKeys.interest, Interests.gamesTech),
        ProfileSignal.maxWeight,
      );
    });
  });

  group('check-in timing', () {
    final outing = Outing(
      id: 'o',
      request: sampleRequest(day: saturday),
      pick: samplePick('a'),
      chosenAt: wednesday,
      chosenBy: ChosenBy.wheel,
    );

    test('opens at midnight after the day of the outing', () {
      expect(outing.checkinDue(wednesday), isFalse);
      expect(outing.checkinDue(DateTime(2026, 12, 12, 23, 59)), isFalse);
      expect(outing.checkinDue(DateTime(2026, 12, 13)), isTrue);
      expect(outing.checkinDue(DateTime(2026, 12, 20)), isTrue);
    });

    test('is asked only once', () {
      final answered = outing.withReport(
        OutingReport(went: false, answeredAt: DateTime(2026, 12, 13, 9)),
      );
      expect(answered.checkinDue(DateTime(2026, 12, 14)), isFalse);
    });
  });

  group('dates and links', () {
    test('"this weekend" is the next weekend day that is still ahead', () {
      // A weekday: the coming Saturday.
      expect(weekendDay(wednesday), saturday);
      expect(weekendDay(DateTime(2026, 12, 11, 23)), saturday);
      // Saturday morning: today. Saturday afternoon: the Sunday.
      expect(weekendDay(DateTime(2026, 12, 12, 9)), saturday);
      expect(weekendDay(DateTime(2026, 12, 12, 10, 30)), saturday);
      expect(
        weekendDay(DateTime(2026, 12, 12, 10, 31)),
        DateTime(2026, 12, 13),
      );
      expect(weekendDay(DateTime(2026, 12, 12, 18)), DateTime(2026, 12, 13));
      // Sunday morning: today. Sunday afternoon: the next Saturday.
      expect(weekendDay(DateTime(2026, 12, 13, 8)), DateTime(2026, 12, 13));
      expect(weekendDay(DateTime(2026, 12, 13, 16)), DateTime(2026, 12, 19));
      // Across a month end.
      expect(weekendDay(DateTime(2026, 12, 30)), DateTime(2027, 1, 2));
    });

    test('the Maps link is a plain search that needs no key', () {
      final link = mapsSearchLink('Café Buur', 'Köln');
      expect(link.host, 'www.google.com');
      expect(link.path, '/maps/search/');
      expect(link.queryParameters, {'api': '1', 'query': 'Café Buur, Köln'});
    });
  });

  group('profile page sentences', () {
    final s = stringsFor('en');

    test('come from the answers, in a fixed order', () {
      final sentences = profileSentences(founderProfile(), s);
      expect(
        [for (final sentence in sentences) sentence.text],
        [
          'On a free day, this pulls you in: games and tech, sport and action.',
          'You want days out at full power.',
        ],
      );
      expect(sentences.every((sentence) => !sentence.edited), isTrue);
    });

    test('a sentence the user reworded replaces the generated one', () {
      final profile = founderProfile()
          .withNote(
            ProfileNote(
              id: 'n1',
              text: 'I like it wild.',
              updatedAt: wednesday,
              replacesKey: SignalKeys.energy,
            ),
          )
          .withNote(
            ProfileNote(
              id: 'n2',
              text: 'Anything with a view.',
              updatedAt: wednesday,
            ),
          );
      final sentences = profileSentences(profile, s);
      expect(
        [for (final sentence in sentences) sentence.text],
        [
          'On a free day, this pulls you in: games and tech, sport and action.',
          'I like it wild.',
          'Anything with a view.',
        ],
      );
      expect(sentences[1].edited, isTrue);
      expect(sentences[1].signalKey, SignalKeys.energy);
      expect(sentences[2].signalKey, isNull);
    });

    test('what feedback taught is shown too', () {
      final profile = learnFromRejection(
        const Profile(),
        samplePick('a'),
        RejectReason.tooExpensive,
        wednesday,
      );
      expect(
        [for (final sentence in profileSentences(profile, s)) sentence.text],
        [s.profilePriceSensitive],
      );
    });

    test('an interest that was turned down is no longer listed', () {
      var profile = founderProfile();
      for (var i = 0; i < 2; i++) {
        profile = learnFromRejection(
          profile,
          samplePick('a'),
          RejectReason.notMyThing,
          wednesday,
        );
      }
      expect(
        profileSentences(profile, s).first.text,
        'On a free day, this pulls you in: sport and action.',
      );
    });
  });
}
