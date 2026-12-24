import 'package:flutter_test/flutter_test.dart';
import 'package:outing_picker/domain/profile.dart';
import 'package:outing_picker/domain/quiz.dart';
import 'package:outing_picker/l10n/app_strings.dart';

void main() {
  for (final code in supportedLanguageCodes) {
    group('language $code', () {
      final s = stringsFor(code);

      test('is its own string table', () {
        expect(s.languageCode, code);
      });

      test('has a text for every quiz question and option', () {
        for (final question in quizQuestions) {
          expect(
            s.questionTexts[question.id],
            isNotEmpty,
            reason: 'question ${question.id}',
          );
          for (final option in question.options) {
            expect(
              s.optionTexts['${question.id}.$option'],
              isNotEmpty,
              reason: 'option ${question.id}.$option',
            );
          }
        }
      });

      test('has a profile sentence for every single-answer option', () {
        for (final question in quizQuestions.where((q) => !q.multi)) {
          for (final option in question.options) {
            expect(
              s.sentenceTexts['${question.id}.$option'],
              isNotEmpty,
              reason: 'sentence ${question.id}.$option',
            );
          }
        }
      });

      test('has an in-sentence wording for every answer a reason names', () {
        final named = [
          for (final question in quizQuestions.where((q) => q.multi))
            for (final option in question.options) '${question.id}.$option',
          '${SignalKeys.energy}.easy',
          '${SignalKeys.energy}.full_power',
          '${SignalKeys.crowds}.avoid',
          '${SignalKeys.novelty}.surprise_me',
        ];
        for (final key in named) {
          expect(s.shortTexts[key], isNotEmpty, reason: 'short $key');
        }
      });

      test('has no text for an id that does not exist', () {
        final ids = {
          for (final question in quizQuestions)
            for (final option in question.options) '${question.id}.$option',
        };
        for (final table in [s.optionTexts, s.shortTexts, s.sentenceTexts]) {
          expect(table.keys.where((k) => !ids.contains(k)), isEmpty);
        }
        expect(s.questionTexts.keys.toSet(), {
          for (final question in quizQuestions) question.id,
        });
      });
    });
  }

  test('prices read naturally in both languages', () {
    final en = stringsFor('en');
    final de = stringsFor('de');
    expect(en.range(72, 128), '€72–128');
    expect(de.range(72, 128), '72–128 €');
    expect(en.range(40, 40), '€40');
    expect(en.range(0, 0), en.free);
    expect(de.range(0, 0), de.free);
    expect(en.priceForParty(72, 128, 2), 'About €72–128 for two');
    expect(en.priceForParty(0, 0, 2), en.free);
    expect(en.clock(13 * 60 + 30), '13:30');
    expect(en.clock(9 * 60), '09:00');
  });

  test('lists are joined with commas only', () {
    // Items like "games and tech" hold an "and" of their own.
    for (final code in supportedLanguageCodes) {
      final s = stringsFor(code);
      expect(s.list(['a', 'b', 'c']), 'a, b, c');
      expect(s.list(['a']), 'a');
      expect(s.list([]), '');
    }
    expect(
      stringsFor('en').becauseYouSaid(['games and tech', 'full power']),
      'Because you said: games and tech, full power.',
    );
  });

  test('an unknown language falls back to English', () {
    expect(stringsFor('fr').languageCode, 'en');
  });
}
