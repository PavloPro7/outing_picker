/// The seams between the app and everything outside it. Each interface is
/// narrow and speaks only in domain models, so a demo implementation can be
/// swapped for the real one in a single line in main.dart.
library;

import 'outing.dart';
import 'profile.dart';

/// Thrown when stored data cannot be read or written right now.
class StorageException implements Exception {
  const StorageException(this.message);
  final String message;

  @override
  String toString() => 'StorageException: $message';
}

/// Thrown when the pick engine cannot answer right now (offline, quota,
/// server error). Nothing was saved and the same call can be retried.
class PicksUnavailableException implements Exception {
  const PicksUnavailableException(this.message);
  final String message;

  @override
  String toString() => 'PicksUnavailableException: $message';
}

/// Thrown when no weather outlook is available for the city and day.
class WeatherUnavailableException implements Exception {
  const WeatherUnavailableException(this.message);
  final String message;

  @override
  String toString() => 'WeatherUnavailableException: $message';
}

/// Stores the one profile of this user.
abstract interface class ProfileRepository {
  /// An empty [Profile] for a new user. Throws [StorageException].
  Future<Profile> load();

  /// Throws [StorageException].
  Future<void> save(Profile profile);

  /// Deletes the profile for good. Throws [StorageException].
  Future<void> clear();
}

/// Stores the picks the user chose and what came of them.
///
/// An implementation may only persist what the place-data provider allows.
/// For Google Maps data that is the place ids and the user's own answers,
/// so such an implementation re-fetches the pick texts when it loads.
abstract interface class OutingRepository {
  /// Oldest first. Throws [StorageException].
  Future<List<Outing>> load();

  /// Inserts [outing], or replaces the one with the same id.
  /// Throws [StorageException].
  Future<void> save(Outing outing);

  /// Deletes every outing for good. Throws [StorageException].
  Future<void> clear();
}

/// The pick engine. It runs on the server from Stage 3 on.
abstract interface class PickService {
  /// Up to three plans made of real places, each under the budget cap.
  /// An empty [PickSet] says why in [PickSet.emptyReason].
  ///
  /// Throws [PicksUnavailableException] when the engine cannot answer.
  Future<PickSet> picks(PickQuery query);
}

/// Looks up places. For now only the cities the user can ask for.
abstract interface class PlaceSource {
  /// City names that fit what the user typed, best first. An empty [typed]
  /// returns a few suggestions. No match is an empty list, never an error.
  Future<List<String>> cities(String typed);
}

enum WeatherKind { cold, mild, warm }

class WeatherOutlook {
  const WeatherOutlook({
    required this.kind,
    required this.lowC,
    required this.highC,
    required this.isForecast,
  });

  final WeatherKind kind;
  final int lowC;
  final int highC;

  /// False when this is only what is typical for the season.
  final bool isForecast;
}

abstract interface class WeatherSource {
  /// Throws [WeatherUnavailableException].
  Future<WeatherOutlook> outlook(String city, DateTime day);
}

/// Funnel events. Fire and forget: logging never throws and is never awaited.
abstract interface class Analytics {
  void log(String event, [Map<String, Object?> props = const {}]);
}

/// Implemented by an [Analytics] that keeps its events readable in the app.
abstract interface class EventLog {
  /// "name {props}" lines, oldest first.
  List<String> get lines;
}

/// Implemented by a demo [PickService] whose next call can be made to fail,
/// so the error state can be shown on purpose.
abstract interface class FailureSwitch {
  bool get failNext;
  set failNext(bool value);
}

/// Opens a web link outside the app.
abstract interface class LinkOpener {
  /// False when the link could not be opened.
  Future<bool> open(Uri link);
}

/// The time source. Tests and the demo can move it.
abstract interface class Clock {
  DateTime now();
}

/// A clock that can be pushed forward. Only demo and test clocks are.
abstract interface class AdjustableClock implements Clock {
  void advance(Duration by);
}

/// The names of the funnel events.
abstract final class Events {
  static const quizStarted = 'quiz_started';
  static const quizCompleted = 'quiz_completed';
  static const quizSkipped = 'quiz_skipped';
  static const picksRequested = 'picks_requested';
  static const picksShown = 'picks_shown';
  static const picksEmpty = 'picks_empty';
  static const picksFailed = 'picks_failed';
  static const pickRejected = 'pick_rejected';
  static const pickChosen = 'pick_chosen';
  static const wheelSpun = 'wheel_spun';
  static const linkOpened = 'link_opened';
  static const checkinAnswered = 'checkin_answered';
  static const outingWent = 'outing_went';
  static const dataDeleted = 'data_deleted';
  static const signedIn = 'signed_in';
  static const signedOut = 'signed_out';
}
