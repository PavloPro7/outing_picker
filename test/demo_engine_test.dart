import 'package:flutter_test/flutter_test.dart';
import 'package:outing_picker/data/demo/demo_catalog.dart';
import 'package:outing_picker/data/demo/demo_pick_service.dart';
import 'package:outing_picker/data/demo/demo_place_source.dart';
import 'package:outing_picker/domain/outing.dart';
import 'package:outing_picker/domain/profile.dart';
import 'package:outing_picker/domain/quiz.dart';
import 'package:outing_picker/domain/services.dart';
import 'package:outing_picker/l10n/app_strings.dart';

import 'fakes.dart';

final _engine = DemoPickService(delay: Duration.zero);

PickSet _picks(
  Profile profile, {
  OutingRequest? request,
  Set<String> exclude = const {},
  String language = 'en',
  DateTime? now,
}) => _engine.buildPicks(
  PickQuery(
    request: request ?? sampleRequest(),
    profile: profile,
    languageCode: language,
    now: now ?? wednesday,
    excludePickIds: exclude,
  ),
);

/// Every pick the engine would ever offer for this profile and request:
/// asks again and again, each time leaving out what was already seen.
List<Pick> _everything(
  Profile profile, {
  OutingRequest? request,
  DateTime? now,
}) {
  final all = <Pick>[];
  while (true) {
    final next = _picks(
      profile,
      request: request,
      now: now,
      exclude: {for (final pick in all) pick.id},
    );
    if (next.picks.isEmpty) return all;
    all.addAll(next.picks);
  }
}

Set<String> _ids(Iterable<Pick> picks) => {for (final pick in picks) pick.id};

Profile _with(String key, List<String> values) => founderProfile().withAnswer(
  key,
  values,
  source: SignalSource.quiz,
  now: wednesday,
);

final _monday = DateTime(2026, 12, 14);
final _januarySaturday = DateTime(2027, 1, 16);

void main() {
  group('three picks', () {
    test('the founder gets his three, best match first', () {
      final set = _picks(founderProfile());
      expect(
        [for (final pick in set.picks) pick.id],
        ['kart_game', 'arcade', 'boulder'],
      );
      expect(
        [for (final pick in set.picks) pick.badge],
        [PickBadge.surprise, PickBadge.safeBet, PickBadge.none],
      );
      expect(set.emptyReason, isNull);
      expect(set.languageCode, 'en');
    });

    test('the same question always gets the same answer', () {
      final first = _picks(founderProfile());
      final second = _picks(founderProfile());
      expect(
        [for (final pick in second.picks) pick.id],
        [for (final pick in first.picks) pick.id],
      );
    });

    test('prices are per-person estimates times the party', () {
      final kart = _picks(founderProfile()).picks.first;
      // BattleKart 20 to 40 and Café Buur 16 to 24, for two people.
      expect(kart.minEur, 72);
      expect(kart.maxEur, 128);
      final forFour = _picks(
        founderProfile(),
        request: sampleRequest(people: 4, budgetEur: 400),
      ).picks.firstWhere((pick) => pick.id == 'kart_game');
      expect(forFour.maxEur, 256);
      expect(
        kart.stops.every((stop) => stop.priceBasis == PriceBasis.estimate),
        isTrue,
      );
    });

    test('the number of stops follows the request', () {
      for (final stops in [1, 2, 3]) {
        final set = _picks(
          founderProfile(),
          request: sampleRequest(stops: stops),
        );
        expect(set.picks, isNotEmpty);
        for (final pick in set.picks) {
          expect(pick.stops, hasLength(stops), reason: pick.id);
          final starts = [for (final stop in pick.stops) stop.startMinutes!];
          expect(starts, [...starts]..sort(), reason: 'in order of time');
        }
      }
    });

    test('every pick names its source', () {
      for (final pick in _everything(founderProfile())) {
        expect(pick.credits, isNotEmpty, reason: pick.id);
      }
    });

    test('there are three picks whenever three plans fit', () {
      // At 100 euros for two no "surprise" plan fits. Three still come.
      final set = _picks(
        founderProfile(),
        request: sampleRequest(budgetEur: 100),
      );
      expect(set.picks, hasLength(3));
      expect(_ids(set.picks).length, 3);
      expect(
        set.picks.where((pick) => pick.badge == PickBadge.surprise),
        isEmpty,
      );
      expect(
        set.picks.where((pick) => pick.badge == PickBadge.safeBet),
        hasLength(1),
      );
    });

    test('fewer plans than three are all shown', () {
      final all = _everything(founderProfile());
      final leftOut = _ids(all.skip(2));
      final set = _picks(founderProfile(), exclude: leftOut);
      expect(set.picks, hasLength(2));
    });

    test('a third pick comes from a different corner when there is one', () {
      final set = _picks(founderProfile());
      final corners = {for (final pick in set.picks) pick.interests.first};
      expect(corners.length, greaterThan(1));
    });
  });

  group('the reason', () {
    test('names only answers that match the pick', () {
      final picks = _picks(founderProfile()).picks;
      final kart = picks.firstWhere((pick) => pick.id == 'kart_game');
      expect(kart.matched, [
        'games and tech',
        'sport and action',
        'full power',
      ]);
      expect(
        kart.reason,
        startsWith(
          'Because you said: games and tech, sport and action, full power.',
        ),
      );
      final boulder = picks.firstWhere((pick) => pick.id == 'boulder');
      expect(boulder.matched, ['sport and action', 'full power']);
      expect(boulder.reason, isNot(contains('games and tech')));
    });

    test('says so when a pick is outside the stated interests', () {
      final all = _everything(founderProfile());
      final art = all.firstWhere((pick) => pick.id == 'art');
      expect(art.matched, isEmpty);
      expect(art.reason, startsWith(stringsFor('en').outsideUsual));
    });

    test('claims nothing when every question was skipped', () {
      var skipped = const Profile();
      for (final question in quizQuestions) {
        skipped = skipped.withQuestionAsked(question.id);
      }
      final set = _picks(skipped);
      expect(set.picks, hasLength(3));
      for (final pick in set.picks) {
        expect(pick.matched, isEmpty, reason: pick.id);
        expect(pick.reason, startsWith(stringsFor('en').noAnswersYet));
        expect(pick.reason, isNot(contains('Because you said')));
      }
    });

    test('is written in the language that was asked for', () {
      final de = _picks(founderProfile(), language: 'de');
      expect(de.languageCode, 'de');
      expect(de.picks.first.title, 'Kartfahren im Videospiel');
      expect(de.picks.first.reason, startsWith('Weil du gesagt hast:'));
      // A language the demo has no texts for is answered in English, and
      // the answer says so.
      expect(_picks(founderProfile(), language: 'fr').languageCode, 'en');
    });
  });

  group('budget', () {
    test('no pick ever costs more than the cap, even at its upper end', () {
      for (final budget in [20, 50, 100, 140, 200, 500]) {
        for (final stops in [1, 2, 3]) {
          for (final people in [1, 2, 4]) {
            final request = sampleRequest(
              budgetEur: budget,
              stops: stops,
              people: people,
            );
            for (final pick in _everything(
              founderProfile(),
              request: request,
            )) {
              expect(
                pick.maxEur,
                lessThanOrEqualTo(budget),
                reason: '${pick.id} for $budget, $stops stops, $people people',
              );
              expect(BudgetCheck.of(pick, request).fits, isTrue);
            }
          }
        }
      }
    });

    test('says "budget too low" when only the budget is in the way', () {
      final set = _picks(
        founderProfile(),
        request: sampleRequest(budgetEur: 10),
      );
      expect(set.picks, isEmpty);
      expect(set.emptyReason, PicksEmptyReason.budgetTooLow);
    });

    test('a small budget still gets the free plans', () {
      final set = _picks(
        founderProfile(),
        request: sampleRequest(budgetEur: 10, stops: 1),
      );
      expect(set.picks, isNotEmpty);
      expect(set.picks.every((pick) => pick.maxEur == 0), isTrue);
    });

    test('after "too expensive" it aims a fifth below the cap', () {
      final request = sampleRequest(budgetEur: 140);
      expect(
        _ids(_everything(founderProfile(), request: request)),
        contains('kart_game'), // up to 128: fits 140
      );
      final careful = founderProfile().nudged(
        SignalKeys.priceSensitive,
        SignalKeys.yes,
        1,
        source: SignalSource.feedback,
        now: wednesday,
      );
      final picks = _everything(careful, request: request);
      expect(picks, isNotEmpty);
      for (final pick in picks) {
        expect(pick.maxEur, lessThanOrEqualTo(112), reason: pick.id);
      }
      expect(_ids(picks), isNot(contains('kart_game')));
    });
  });

  group('deal-breakers and feedback', () {
    test('loud places never show up for someone who hates them', () {
      final ids = _ids(
        _everything(_with(SignalKeys.dealbreaker, ['loud_places'])),
      );
      expect(ids, isNotEmpty);
      expect(
        ids.intersection({'arcade', 'kart_game', 'kart_classic'}),
        isEmpty,
      );
    });

    test('museums, clubs and long walks are left out the same way', () {
      final ids = _ids(
        _everything(
          _with(SignalKeys.dealbreaker, ['museums', 'clubs', 'long_walks']),
        ),
      );
      expect(
        ids.intersection({'art', 'chocolate', 'bar_evening', 'green'}),
        isEmpty,
      );
    });

    test('a family is not sent to a bar', () {
      final ids = _ids(_everything(_with(SignalKeys.company, ['family'])));
      expect(ids, isNot(contains('bar_evening')));
    });

    test('after "too far" only central places are offered', () {
      final near = founderProfile().nudged(
        SignalKeys.nearOnly,
        SignalKeys.yes,
        1,
        source: SignalSource.feedback,
        now: wednesday,
      );
      final ids = _ids(_everything(near));
      expect(
        ids.intersection({'kart_game', 'kart_classic', 'vr_arena', 'green'}),
        isEmpty,
      );
      expect(ids, contains('arcade'));
    });

    test('a place the user has been to is not offered again', () {
      final been = founderProfile().nudged(
        SignalKeys.beenThere,
        'BattleKart Köln',
        1,
        source: SignalSource.checkin,
        now: wednesday,
      );
      expect(_ids(_everything(been)), isNot(contains('kart_game')));
    });

    test('an interest that was turned down sinks in the ranking', () {
      var profile = founderProfile();
      for (var i = 0; i < 2; i++) {
        profile = profile.nudged(
          SignalKeys.interest,
          Interests.gamesTech,
          -0.5,
          source: SignalSource.feedback,
          now: wednesday,
        );
      }
      final first = _picks(profile).picks.first;
      expect(first.interests, isNot(contains(Interests.gamesTech)));
    });
  });

  group('season and opening hours', () {
    test('the Christmas market is part of the plan only while it is open', () {
      final december = _everything(
        founderProfile(),
        request: sampleRequest(stops: 3),
      ).firstWhere((pick) => pick.id == 'boulder');
      expect(december.title, 'Climb and Glühwein');
      expect([
        for (final stop in december.stops) stop.name,
      ], contains('Weihnachtsmarkt am Kölner Dom'));

      final january = _everything(
        founderProfile(),
        request: sampleRequest(stops: 3, day: _januarySaturday),
      ).firstWhere((pick) => pick.id == 'boulder');
      expect(january.title, 'Bouldering in the centre');
      expect([
        for (final stop in january.stops) stop.name,
      ], isNot(contains('Weihnachtsmarkt am Kölner Dom')));
    });

    test('a place that is closed on the day is not offered', () {
      // Monday: 7th Space, THE CHAMBER and Holocafé are closed, and the
      // Kartcenter opens only after the suggested start.
      final ids = _ids(
        _everything(founderProfile(), request: sampleRequest(day: _monday)),
      );
      expect(ids, isNotEmpty);
      expect(
        ids.intersection({'arcade', 'escape', 'vr_arena', 'kart_classic'}),
        isEmpty,
      );
    });

    test('a shopping stroll is not offered on a Sunday', () {
      final sunday = DateTime(2026, 12, 13);
      final shopper = _with(SignalKeys.interest, ['markets_shopping']);
      expect(_ids(_everything(shopper)), contains('stroll')); // a Saturday
      expect(
        _ids(_everything(shopper, request: sampleRequest(day: sunday))),
        isNot(contains('stroll')),
      );
    });

    test('a bar that closes an hour later is not an evening plan', () {
      // CAFE LUZ closes at 20:00 on Sundays; the evening would start at 19:00.
      final sunday = DateTime(2026, 12, 13);
      final nightOwl = _with(SignalKeys.interest, ['music_nightlife']);
      expect(_ids(_everything(nightOwl)), contains('bar_evening'));
      expect(
        _ids(_everything(nightOwl, request: sampleRequest(day: sunday))),
        isNot(contains('bar_evening')),
      );
    });

    test('every stop with hours on record is open at its suggested start', () {
      final places = {
        for (final plan in demoPlans) ...[
          plan.main,
          plan.food,
          plan.between,
          ?plan.seasonalBetween,
        ],
      };
      final byName = {for (final place in places) place.name: place};
      for (final day in [saturday, _monday, _januarySaturday]) {
        final request = sampleRequest(stops: 3, day: day);
        for (final pick in _everything(founderProfile(), request: request)) {
          for (final stop in pick.stops) {
            expect(
              byName[stop.name]!.openAt(day, stop.startMinutes!),
              isTrue,
              reason: '${stop.name} on $day',
            );
          }
        }
      }
    });
  });

  group('the time of day', () {
    final today = DateTime(2026, 12, 9); // the Wednesday of the test clock

    test('for today, nothing is offered that has already started', () {
      final noon = DateTime(2026, 12, 9, 12);
      for (final stops in [1, 2, 3]) {
        final request = sampleRequest(day: today, stops: stops);
        final picks = _everything(
          founderProfile(),
          request: request,
          now: noon,
        );
        for (final pick in picks) {
          for (final stop in pick.stops) {
            expect(
              stop.startMinutes,
              greaterThanOrEqualTo(12 * 60 + 30),
              reason: '${pick.id}: ${stop.name}',
            );
          }
        }
      }
      // With one stop the afternoon plans are still possible at noon.
      expect(
        _everything(
          founderProfile(),
          request: sampleRequest(day: today, stops: 1),
          now: noon,
        ),
        isNotEmpty,
      );
    });

    test('in the morning the whole day is still open', () {
      final morning = DateTime(2026, 12, 9, 9);
      final ids = _ids(
        _everything(
          founderProfile(),
          request: sampleRequest(day: today),
          now: morning,
        ),
      );
      expect(ids, contains('boulder'));
    });

    test('says "too late" when every plan for today has started', () {
      final set = _picks(
        founderProfile(),
        request: sampleRequest(day: today),
        now: DateTime(2026, 12, 9, 21),
      );
      expect(set.picks, isEmpty);
      expect(set.emptyReason, PicksEmptyReason.tooLate);
    });

    test('says "too late" for a day that is over', () {
      final set = _picks(
        founderProfile(),
        request: sampleRequest(day: DateTime(2026, 12, 8)),
      );
      expect(set.emptyReason, PicksEmptyReason.tooLate);
    });

    test('a later day is not touched by the time of asking', () {
      final late = _picks(founderProfile(), now: DateTime(2026, 12, 9, 23));
      expect(late.picks, hasLength(3));
    });
  });

  group('when there is nothing to offer', () {
    test('an unknown city is answered with "unknown city"', () {
      final set = _picks(
        founderProfile(),
        request: sampleRequest(city: 'Lüdenscheid'),
      );
      expect(set.picks, isEmpty);
      expect(set.emptyReason, PicksEmptyReason.unknownCity);
    });

    test('the spellings people type for Köln are understood', () {
      for (final typed in ['Köln', 'koeln', ' Cologne ', 'KÖLN', 'Koln']) {
        expect(demoCityFor(typed), 'Köln', reason: typed);
        expect(
          _picks(founderProfile(), request: sampleRequest(city: typed)).picks,
          isNotEmpty,
          reason: typed,
        );
      }
    });

    test('says "nothing left" once every plan was seen', () {
      final all = _everything(founderProfile());
      expect(all.length, greaterThan(3));
      final set = _picks(founderProfile(), exclude: _ids(all));
      expect(set.picks, isEmpty);
      expect(set.emptyReason, PicksEmptyReason.nothingLeft);
    });

    test('no plan is offered twice for one request', () {
      final all = _everything(founderProfile());
      expect(_ids(all).length, all.length);
    });
  });

  group('the service around the rules', () {
    test('the failure switch fails exactly one call', () async {
      final engine = DemoPickService(delay: Duration.zero)..failNext = true;
      final query = PickQuery(
        request: sampleRequest(),
        profile: founderProfile(),
        languageCode: 'en',
        now: wednesday,
      );
      await expectLater(
        engine.picks(query),
        throwsA(isA<PicksUnavailableException>()),
      );
      expect(engine.failNext, isFalse);
      expect((await engine.picks(query)).picks, hasLength(3));
    });

    test('city suggestions follow what was typed', () async {
      const source = DemoPlaceSource();
      expect(await source.cities(''), hasLength(4));
      expect(await source.cities('cologne'), ['Köln']);
      expect(await source.cities('du'), ['Düsseldorf']);
      expect(await source.cities('lud'), ['Lüdenscheid']);
      expect(await source.cities('xyz'), isEmpty);
    });
  });

  group('the catalog itself', () {
    test('plan ids are unique', () {
      expect({for (final plan in demoPlans) plan.id}.length, demoPlans.length);
    });

    test('every plan serves at least one interest of the quiz', () {
      final known = quizQuestionById(SignalKeys.interest)!.options.toSet();
      for (final plan in demoPlans) {
        expect(plan.interests, isNotEmpty, reason: plan.id);
        expect(known.containsAll(plan.interests), isTrue, reason: plan.id);
      }
    });

    test('every interest of the quiz has at least one plan', () {
      final served = {for (final plan in demoPlans) ...plan.interests};
      expect(
        served,
        containsAll(quizQuestionById(SignalKeys.interest)!.options),
      );
    });

    test('every website is an https link', () {
      for (final plan in demoPlans) {
        for (final place in [
          plan.main,
          plan.food,
          plan.between,
          ?plan.seasonalBetween,
        ]) {
          final website = place.website;
          if (website == null) continue;
          final link = Uri.parse(website);
          expect(link.scheme, 'https', reason: place.name);
          expect(link.host, isNotEmpty, reason: place.name);
        }
      }
    });

    test('someone who avoids crowds gets no Christmas market', () {
      final request = sampleRequest(stops: 3);
      bool hasMarket(Profile profile) =>
          _everything(profile, request: request).any(
            (pick) => pick.stops.any(
              (stop) =>
                  stop.name.contains('Weihnachtsmarkt') ||
                  stop.name == 'Markt der Engel',
            ),
          );
      expect(hasMarket(founderProfile()), isTrue);
      expect(hasMarket(_with(SignalKeys.crowds, ['avoid'])), isFalse);
      expect(hasMarket(_with(SignalKeys.dealbreaker, ['queues'])), isFalse);
    });
  });
}
