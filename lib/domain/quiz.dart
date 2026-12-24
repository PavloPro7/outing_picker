/// The start quiz. Texts live in the string tables (lib/l10n), keyed by the
/// ids below; test/strings_test.dart checks that no language misses one.
library;

import 'profile.dart';

class QuizQuestion {
  const QuizQuestion(this.id, this.options, {this.multi = false});

  /// Also the signal key the answer is stored under.
  final String id;
  final List<String> options;

  /// True when several options can be chosen.
  final bool multi;
}

abstract final class Interests {
  static const gamesTech = 'games_tech';
  static const sportAction = 'sport_action';
  static const foodDrinks = 'food_drinks';
  static const natureQuiet = 'nature_quiet';
  static const cultureHistory = 'culture_history';
  static const musicNightlife = 'music_nightlife';
  static const makingThings = 'making_things';
  static const marketsShopping = 'markets_shopping';
}

const quizQuestions = <QuizQuestion>[
  QuizQuestion(SignalKeys.interest, [
    Interests.gamesTech,
    Interests.sportAction,
    Interests.foodDrinks,
    Interests.natureQuiet,
    Interests.cultureHistory,
    Interests.musicNightlife,
    Interests.makingThings,
    Interests.marketsShopping,
  ], multi: true),
  // Deal-breakers come early: a pick that ignores one is a bad pick.
  QuizQuestion(SignalKeys.dealbreaker, [
    'queues',
    'loud_places',
    'long_walks',
    'museums',
    'clubs',
  ], multi: true),
  QuizQuestion(SignalKeys.energy, ['easy', 'balanced', 'full_power']),
  QuizQuestion(SignalKeys.novelty, ['surprise_me', 'mix', 'known_safe']),
  QuizQuestion(SignalKeys.crowds, ['love_buzz', 'dont_mind', 'avoid']),
  QuizQuestion(SignalKeys.company, ['alone', 'partner', 'friends', 'family']),
  QuizQuestion(SignalKeys.food, ['cheap_good', 'special_places', 'dont_care']),
  QuizQuestion(SignalKeys.transport, [
    'on_foot',
    'public_transport',
    'car',
    'bike_scooter',
  ]),
];

QuizQuestion? quizQuestionById(String id) {
  for (final q in quizQuestions) {
    if (q.id == id) return q;
  }
  return null;
}

/// The next question the user has not seen yet, or null when all are done.
QuizQuestion? nextUnaskedQuestion(Profile profile) {
  for (final q in quizQuestions) {
    if (!profile.askedQuestionIds.contains(q.id)) return q;
  }
  return null;
}
