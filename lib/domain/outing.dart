/// A request, the picks that answer it, and the outing that follows.
/// Pure data: no Flutter and no storage.
library;

import 'profile.dart';

enum Party { alone, partner, friends, family }

class OutingRequest {
  const OutingRequest({
    required this.city,
    required this.day,
    required this.budgetEur,
    required this.party,
    required this.people,
    required this.stops,
  });

  final String city;

  /// The day of the outing, at local midnight.
  final DateTime day;

  /// The hard cap for the whole plan and everyone in it.
  final int budgetEur;
  final Party party;
  final int people;

  /// 1 to 3.
  final int stops;

  int get perPersonEur => budgetEur ~/ people;

  OutingRequest copyWith({
    String? city,
    DateTime? day,
    int? budgetEur,
    Party? party,
    int? people,
    int? stops,
  }) => OutingRequest(
    city: city ?? this.city,
    day: day ?? this.day,
    budgetEur: budgetEur ?? this.budgetEur,
    party: party ?? this.party,
    people: people ?? this.people,
    stops: stops ?? this.stops,
  );
}

enum StopKind { activity, food, between }

enum Setting { indoor, outdoor, mixed }

enum PickBadge { none, safeBet, surprise }

/// Where a price comes from. Only [listed] prices are the venue's own.
enum PriceBasis { estimate, listed }

class PickStop {
  const PickStop({
    required this.placeId,
    required this.name,
    required this.kind,
    required this.description,
    required this.minEur,
    required this.maxEur,
    required this.setting,
    this.area,
    this.address,
    this.startMinutes,
    this.bookingUrl,
    this.websiteUrl,
    this.bookAhead = false,
    this.priceBasis = PriceBasis.estimate,
  });

  /// The id of the place at the data provider. Storage may have to keep
  /// only this and re-fetch the rest (see OutingRepository).
  final String placeId;
  final String name;
  final StopKind kind;
  final String description;

  /// Estimated cost for the whole party, in euros.
  final int minEur;
  final int maxEur;
  final Setting setting;

  /// The part of town, for example "Ossendorf".
  final String? area;
  final String? address;

  /// Suggested start, in minutes after midnight.
  final int? startMinutes;
  final Uri? bookingUrl;
  final Uri? websiteUrl;
  final bool bookAhead;
  final PriceBasis priceBasis;

  bool get isFree => maxEur == 0;

  /// The link to book or check the place, if the data has one.
  Uri? get link => bookingUrl ?? websiteUrl;
}

/// Where the data of a pick comes from. Shown under every pick, because
/// place-data providers require their credit next to the text.
class SourceCredit {
  const SourceCredit(this.label, [this.url]);

  final String label;
  final Uri? url;
}

class Pick {
  const Pick({
    required this.id,
    required this.title,
    required this.reason,
    required this.stops,
    this.matched = const [],
    this.interests = const [],
    this.caution,
    this.badge = PickBadge.none,
    this.credits = const [],
  });

  final String id;
  final String title;

  /// "Why this is for you", already in the user's language.
  final String reason;

  /// The profile answers the reason is built on, as readable labels.
  final List<String> matched;

  /// Interest ids this pick serves. The learning loop uses them.
  final List<String> interests;
  final String? caution;
  final List<PickStop> stops;
  final PickBadge badge;
  final List<SourceCredit> credits;

  int get minEur => stops.fold(0, (sum, s) => sum + s.minEur);
  int get maxEur => stops.fold(0, (sum, s) => sum + s.maxEur);

  PickStop get mainStop => stops.firstWhere(
    (s) => s.kind == StopKind.activity,
    orElse: () => stops.first,
  );

  /// The first stop that has to be booked ahead and has a link, if any.
  PickStop? get firstToBook {
    for (final s in stops) {
      if (s.bookAhead && s.link != null) return s;
    }
    return null;
  }

  /// The stop whose site is the next step of the user: the one to book,
  /// else the main stop, else any stop that has a link.
  PickStop? get nextToOpen {
    final toBook = firstToBook;
    if (toBook != null) return toBook;
    if (mainStop.link != null) return mainStop;
    for (final s in stops) {
      if (s.link != null) return s;
    }
    return null;
  }

  Setting get setting {
    final settings = {for (final s in stops) s.setting};
    return settings.length == 1 ? settings.first : Setting.mixed;
  }
}

enum PicksEmptyReason { unknownCity, budgetTooLow, tooLate, nothingLeft }

class PickSet {
  const PickSet(this.picks, {required this.languageCode}) : emptyReason = null;

  const PickSet.empty(PicksEmptyReason reason, {required this.languageCode})
    : picks = const [],
      emptyReason = reason;

  final List<Pick> picks;
  final PicksEmptyReason? emptyReason;

  /// The language the texts are really in. It can differ from the language
  /// that was asked for when the engine only writes English.
  final String languageCode;
}

class PickQuery {
  const PickQuery({
    required this.request,
    required this.profile,
    required this.languageCode,
    required this.now,
    this.excludePickIds = const {},
  });

  final OutingRequest request;
  final Profile profile;

  /// The moment of asking. In a request for today nothing may start
  /// before it; a request for a past day has no answer.
  final DateTime now;

  /// The language the texts of the picks should be written in.
  final String languageCode;

  /// Picks the user has already seen and turned down for this request.
  final Set<String> excludePickIds;
}

enum RejectReason { tooExpensive, notMyThing, beenThere, tooFar }

/// The budget check done in the app, whatever the engine claims.
class BudgetCheck {
  const BudgetCheck({
    required this.minEur,
    required this.maxEur,
    required this.capEur,
  });

  factory BudgetCheck.of(Pick pick, OutingRequest request) => BudgetCheck(
    minEur: pick.minEur,
    maxEur: pick.maxEur,
    capEur: request.budgetEur,
  );

  final int minEur;
  final int maxEur;
  final int capEur;

  /// A plan fits only when even its upper estimate stays under the cap.
  bool get fits => maxEur <= capEur;

  int get leftEur => capEur - maxEur;

  /// The part of the cap the upper estimate uses, from 0 to 1.
  double get share =>
      capEur <= 0 ? 1 : (maxEur / capEur).clamp(0.0, 1.0).toDouble();
}

enum ChosenBy { tap, wheel }

enum NotGoneReason {
  noTime,
  weather,
  companyCancelled,
  bookingFailed,
  changedMind,
}

class OutingReport {
  const OutingReport({
    required this.went,
    required this.answeredAt,
    this.rating,
    this.spentEur,
    this.notGoneReason,
  });

  final bool went;
  final DateTime answeredAt;

  /// 1 to 5, only when [went].
  final int? rating;

  /// What the whole party really spent, if the user says.
  final int? spentEur;
  final NotGoneReason? notGoneReason;
}

/// A pick the user chose, and later what came of it.
class Outing {
  const Outing({
    required this.id,
    required this.request,
    required this.pick,
    required this.chosenAt,
    required this.chosenBy,
    this.report,
  });

  final String id;
  final OutingRequest request;
  final Pick pick;
  final DateTime chosenAt;
  final ChosenBy chosenBy;
  final OutingReport? report;

  /// The check-in opens at midnight after the day of the outing.
  DateTime get checkinFrom =>
      DateTime(request.day.year, request.day.month, request.day.day + 1);

  bool checkinDue(DateTime now) => report == null && !now.isBefore(checkinFrom);

  Outing withReport(OutingReport report) => Outing(
    id: id,
    request: request,
    pick: pick,
    chosenAt: chosenAt,
    chosenBy: chosenBy,
    report: report,
  );
}
