import '../../domain/dates.dart';
import '../../domain/outing.dart';
import '../../domain/profile.dart';
import '../../domain/quiz.dart';
import '../../domain/services.dart';
import '../../l10n/app_strings.dart';
import 'demo_catalog.dart';
import 'demo_place_source.dart';

/// A stand-in for the pick engine: real rules over a small hand-made
/// catalog (demo_catalog.dart).
///
/// What is real: the budget cap, the season, the opening hours on record,
/// the time of day, the deal-breakers and the ranking by the user's answers
/// are worked out for every request, and a reason only names answers that
/// really matched.
///
/// What is not: there is no AI model and no live data. The catalog covers
/// Köln only and its prices are estimates by category. The app labels all
/// of it as demo data.
class DemoPickService implements PickService, FailureSwitch {
  DemoPickService({
    this.delay = const Duration(milliseconds: 1200),
    List<DemoPlan>? plans,
  }) : _plans = plans ?? demoPlans;

  /// Simulated answer time, so the loading state can be seen.
  final Duration delay;
  final List<DemoPlan> _plans;

  /// When true the next call fails once. A switch in Settings sets it, so
  /// the error state can be shown on purpose and runs stay repeatable.
  @override
  bool failNext = false;

  @override
  Future<PickSet> picks(PickQuery query) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (failNext) {
      failNext = false;
      throw const PicksUnavailableException('Demo failure switched on');
    }
    return buildPicks(query);
  }

  /// The rules without the delay. Tests call this directly.
  PickSet buildPicks(PickQuery query) {
    final lang = query.languageCode == 'de' ? 'de' : 'en';
    final request = query.request;
    if (demoCityFor(request.city) == null) {
      return PickSet.empty(PicksEmptyReason.unknownCity, languageCode: lang);
    }
    final profile = query.profile;

    // In a request for today, a stop needs time to be reached.
    final today = dateOnly(query.now);
    if (request.day.isBefore(today)) {
      return PickSet.empty(PicksEmptyReason.tooLate, languageCode: lang);
    }
    final earliestStart = request.day == today
        ? minutesOfDay(query.now) + leadMinutes
        : 0;

    // After "too expensive" the engine aims a fifth below the cap.
    final cap = profile.has(SignalKeys.priceSensitive, SignalKeys.yes)
        ? (request.budgetEur * 0.8).floor()
        : request.budgetEur;

    // Someone who avoids crowds or hates queues gets no busy extra stop.
    final calm =
        profile.has(SignalKeys.crowds, 'avoid') ||
        profile.has(SignalKeys.dealbreaker, 'queues');

    final candidates = <_Candidate>[];
    var cutByBudget = false;
    var cutByTime = false;
    for (var i = 0; i < _plans.length; i++) {
      final plan = _plans[i];
      if (query.excludePickIds.contains(plan.id)) continue;
      if (_blocked(plan, profile)) continue;
      final built = _build(plan, request, lang, calm: calm);
      if (built == null) continue; // closed on that day
      if (built.stops.first.startMinutes! < earliestStart) {
        cutByTime = true;
        continue;
      }
      final maxEur = built.stops.fold<int>(0, (sum, s) => sum + s.maxEur);
      if (maxEur > cap) {
        cutByBudget = true;
        continue;
      }
      candidates.add(
        _Candidate(plan, built.stops, built.title, _score(plan, profile), i),
      );
    }
    if (candidates.isEmpty) {
      return PickSet.empty(
        cutByBudget
            ? PicksEmptyReason.budgetTooLow
            : cutByTime
            ? PicksEmptyReason.tooLate
            : PicksEmptyReason.nothingLeft,
        languageCode: lang,
      );
    }

    final strings = stringsFor(lang);
    return PickSet([
      for (final (candidate, badge) in _choose(candidates))
        _toPick(candidate, badge, profile, strings),
    ], languageCode: lang);
  }

  bool _blocked(DemoPlan plan, Profile profile) {
    bool hates(String what) => profile.has(SignalKeys.dealbreaker, what);
    if (plan.loud && hates('loud_places')) return true;
    if (plan.crowded && hates('queues')) return true;
    if (plan.museum && hates('museums')) return true;
    if (plan.nightlife && hates('clubs')) return true;
    if (plan.longWalk && hates('long_walks')) return true;
    if (plan.nightlife && profile.has(SignalKeys.company, 'family')) {
      return true;
    }
    if (!plan.main.central &&
        profile.has(SignalKeys.nearOnly, SignalKeys.yes)) {
      return true;
    }
    return profile.has(SignalKeys.beenThere, plan.main.name);
  }

  /// The stops of [plan] for the request, or null when a stop is closed.
  ({List<PickStop> stops, String title})? _build(
    DemoPlan plan,
    OutingRequest request,
    String lang, {
    required bool calm,
  }) {
    final day = request.day;
    final people = request.people;

    PickStop stop(DemoPlace place, StopKind kind, int start) => PickStop(
      placeId: place.id,
      name: place.name,
      kind: kind,
      description: place.what.of(lang),
      minEur: place.minPp * people,
      maxEur: place.maxPp * people,
      setting: place.setting,
      area: place.area,
      address: place.address,
      startMinutes: start,
      websiteUrl: place.website == null ? null : Uri.parse(place.website!),
      bookAhead: place.bookAhead,
    );

    if (plan.shopping && day.weekday == DateTime.sunday) return null;
    // The main stop needs more than a quick visit before closing time.
    if (!plan.main.openAt(day, plan.startMain, minutes: _mainStopMinutes)) {
      return null;
    }
    final stops = [stop(plan.main, plan.mainKind, plan.startMain)];
    var title = plan.title;

    if (request.stops >= 2) {
      if (!plan.food.openAt(day, plan.startFood)) return null;
      stops.add(stop(plan.food, StopKind.food, plan.startFood));
    }
    if (request.stops >= 3) {
      final seasonal = plan.seasonalBetween;
      if (seasonal != null &&
          !(calm && seasonal.busy) &&
          seasonal.openAt(day, plan.startBetween)) {
        stops.add(stop(seasonal, StopKind.between, plan.startBetween));
        title = plan.seasonalTitle ?? title;
      } else if (plan.between.openAt(day, plan.startBetween)) {
        stops.add(stop(plan.between, StopKind.between, plan.startBetween));
      } else {
        return null;
      }
    }
    stops.sort((a, b) => a.startMinutes!.compareTo(b.startMinutes!));
    return (stops: stops, title: title.of(lang));
  }

  double _score(DemoPlan plan, Profile profile) {
    var score = 0.0;
    for (final interest in plan.interests) {
      final weight = profile.weight(SignalKeys.interest, interest);
      if (weight > 0) {
        score += 2 * weight;
      } else if (_turnedDown(profile, interest)) {
        score -= 1;
      }
    }
    final energy = profile.value(SignalKeys.energy);
    if (energy != null && plan.energy.contains(energy)) score += 1;

    final busy = plan.crowded || plan.loud;
    switch (profile.value(SignalKeys.crowds)) {
      case 'avoid':
        score += busy ? -2 : 0.5;
      case 'love_buzz':
        score += busy ? 1 : 0;
    }
    switch (profile.value(SignalKeys.novelty)) {
      case 'surprise_me':
        score += plan.unusual ? 1 : 0;
      case 'known_safe':
        score += plan.unusual ? -1 : 0;
    }
    if (profile.has(SignalKeys.food, 'special_places') &&
        plan.interests.contains(Interests.foodDrinks)) {
      score += 0.5;
    }
    return score;
  }

  /// True when feedback brought an interest down to weight zero.
  bool _turnedDown(Profile profile, String interest) => profile.signals.any(
    (s) => s.key == SignalKeys.interest && s.value == interest && s.weight == 0,
  );

  /// Up to three candidates: one surprise and one safe bet when there
  /// are such, filled up from different corners, best match first.
  List<(_Candidate, PickBadge)> _choose(List<_Candidate> candidates) {
    final ranked = [...candidates]
      ..sort((a, b) {
        final byScore = b.score.compareTo(a.score);
        return byScore != 0 ? byScore : a.order.compareTo(b.order);
      });

    final surprise = ranked.where((c) => c.plan.unusual).firstOrNull;
    final safe = ranked.where((c) => !c.plan.unusual).firstOrNull;
    final chosen = <(_Candidate, PickBadge)>[
      if (surprise != null) (surprise, PickBadge.surprise),
      if (safe != null) (safe, PickBadge.safeBet),
    ];
    final rest = ranked.where((c) => c != surprise && c != safe).toList();
    while (chosen.length < 3 && rest.isNotEmpty) {
      // Prefer a plan from a corner the user has not been offered yet.
      final corners = {for (final (c, _) in chosen) c.plan.interests.first};
      final next =
          rest
              .where((c) => !corners.contains(c.plan.interests.first))
              .firstOrNull ??
          rest.first;
      rest.remove(next);
      chosen.add((next, PickBadge.none));
    }
    // Best match first. Which kind of card should lead is not known yet;
    // the position is logged with every choice to find out.
    chosen.sort((a, b) => ranked.indexOf(a.$1).compareTo(ranked.indexOf(b.$1)));
    return chosen;
  }

  Pick _toPick(
    _Candidate candidate,
    PickBadge badge,
    Profile profile,
    AppStrings strings,
  ) {
    final plan = candidate.plan;
    final lang = strings.languageCode;

    // Only answers that really match this plan are named in the reason.
    final matched = <String>[
      for (final interest in plan.interests)
        if (profile.has(SignalKeys.interest, interest))
          strings.short(SignalKeys.interest, interest),
    ];
    final energy = profile.value(SignalKeys.energy);
    if (energy != null &&
        energy != 'balanced' &&
        plan.energy.contains(energy)) {
      matched.add(strings.short(SignalKeys.energy, energy));
    }
    if (profile.has(SignalKeys.crowds, 'avoid') &&
        !plan.crowded &&
        !plan.loud) {
      matched.add(strings.short(SignalKeys.crowds, 'avoid'));
    }
    if (profile.has(SignalKeys.novelty, 'surprise_me') && plan.unusual) {
      matched.add(strings.short(SignalKeys.novelty, 'surprise_me'));
    }
    final why = plan.why.of(lang);
    // The lead-in never claims more than the profile holds.
    final String reason;
    if (matched.isNotEmpty) {
      reason = '${strings.becauseYouSaid(matched)} $why';
    } else if (profile.signals.isEmpty) {
      reason = '${strings.noAnswersYet} $why';
    } else if (profile.values(SignalKeys.interest).isNotEmpty) {
      reason = '${strings.outsideUsual} $why';
    } else {
      reason = why;
    }

    return Pick(
      id: plan.id,
      title: candidate.title,
      reason: reason,
      matched: matched,
      interests: plan.interests,
      caution: plan.caution?.of(lang),
      stops: candidate.stops,
      badge: badge,
      credits: [SourceCredit(strings.demoCredit)],
    );
  }
}

/// How long the main stop of a plan must stay open after its start.
const _mainStopMinutes = 90;

class _Candidate {
  const _Candidate(this.plan, this.stops, this.title, this.score, this.order);

  final DemoPlan plan;
  final List<PickStop> stops;
  final String title;
  final double score;

  /// Position in the catalog. Breaks ties so results are repeatable.
  final int order;
}
