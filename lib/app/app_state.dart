import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart';

import '../domain/learning.dart';
import '../domain/outing.dart';
import '../domain/profile.dart';
import '../domain/services.dart';
import 'app_services.dart';

enum LoadPhase { loading, ready, failed }

/// The state every screen shares: the profile, the chosen outings and the
/// language. It talks to the outside only through [AppServices].
class AppState extends ChangeNotifier {
  AppState(this.services);

  final AppServices services;

  LoadPhase _phase = LoadPhase.loading;
  Profile _profile = const Profile();
  List<Outing> _outings = const [];
  OutingRequest? _lastRequest;

  /// The language the user chose, or null to follow the device.
  final ValueNotifier<Locale?> localeChoice = ValueNotifier(null);

  LoadPhase get phase => _phase;
  Profile get profile => _profile;

  /// Oldest first.
  List<Outing> get outings => _outings;

  /// The last request the user sent, to prefill the next one.
  OutingRequest? get lastRequest => _lastRequest;

  DateTime get now => services.clock.now();

  Future<void> load() async {
    _phase = LoadPhase.loading;
    notifyListeners();
    try {
      _profile = await services.profiles.load();
      _outings = [...await services.outings.load()];
      _phase = LoadPhase.ready;
    } on StorageException {
      _phase = LoadPhase.failed;
    }
    notifyListeners();
  }

  /// The oldest outing whose day-after check-in is waiting, if any.
  Outing? get dueCheckin {
    final time = now;
    for (final outing in _outings) {
      if (outing.checkinDue(time)) return outing;
    }
    return null;
  }

  /// The newest chosen outing that is still ahead of the user.
  Outing? get upcoming {
    final time = now;
    for (final outing in _outings.reversed) {
      if (outing.report == null && !outing.checkinDue(time)) return outing;
    }
    return null;
  }

  @override
  void dispose() {
    localeChoice.dispose();
    super.dispose();
  }

  void rememberRequest(OutingRequest request) {
    _lastRequest = request;
  }

  /// Call after the demo clock was moved, so screens re-read the time.
  void clockMoved() => notifyListeners();

  /// Shows [next] at once and saves it. On a storage error the old profile
  /// comes back and the result is false.
  Future<bool> saveProfile(Profile next) async {
    final previous = _profile;
    _profile = next;
    notifyListeners();
    try {
      await services.profiles.save(next);
      return true;
    } on StorageException {
      _profile = previous;
      notifyListeners();
      return false;
    }
  }

  Future<bool> answer(
    String questionId,
    List<String> values, {
    SignalSource source = SignalSource.quiz,
  }) => saveProfile(
    _profile.withAnswer(questionId, values, source: source, now: now),
  );

  Future<bool> skip(String questionId) =>
      saveProfile(_profile.withQuestionAsked(questionId));

  Future<bool> reject(Pick pick, RejectReason reason) {
    services.analytics.log(Events.pickRejected, {
      'pick': pick.id,
      'reason': reason.name,
    });
    return saveProfile(learnFromRejection(_profile, pick, reason, now));
  }

  /// Saves the chosen pick as an outing. Null when it could not be saved.
  Future<Outing?> choose(
    OutingRequest request,
    Pick pick,
    ChosenBy chosenBy, {
    int? position,
  }) async {
    final time = now;
    final day = request.day;
    final outing = Outing(
      // One outing per day: choosing again for the same day replaces it.
      id: 'outing-${day.year}-${day.month}-${day.day}',
      request: request,
      pick: pick,
      chosenAt: time,
      chosenBy: chosenBy,
    );
    try {
      await services.outings.save(outing);
    } on StorageException {
      return null;
    }
    _outings = [..._outings.where((o) => o.id != outing.id), outing];
    services.analytics.log(Events.pickChosen, {
      'pick': pick.id,
      'by': chosenBy.name,
      'badge': pick.badge.name,
      'position': ?position,
    });
    notifyListeners();
    return outing;
  }

  /// Saves the day-after answer and lets the profile learn from it.
  Future<bool> report(Outing outing, OutingReport report) async {
    final answered = outing.withReport(report);
    try {
      await services.outings.save(answered);
    } on StorageException {
      return false;
    }
    _outings = [
      for (final o in _outings)
        if (o.id == outing.id) answered else o,
    ];
    services.analytics.log(Events.checkinAnswered, {
      'went': report.went,
      'rating': ?report.rating,
      'reason': ?report.notGoneReason?.name,
    });
    if (report.went) {
      services.analytics.log(Events.outingWent, {'pick': outing.pick.id});
    }
    notifyListeners();
    return saveProfile(learnFromReport(_profile, outing, report, now));
  }

  /// Deletes the profile and every outing. False when storage failed.
  Future<bool> deleteEverything() async {
    try {
      await services.profiles.clear();
      await services.outings.clear();
    } on StorageException {
      return false;
    }
    _profile = const Profile();
    _outings = const [];
    _lastRequest = null;
    services.analytics.log(Events.dataDeleted);
    notifyListeners();
    return true;
  }
}
