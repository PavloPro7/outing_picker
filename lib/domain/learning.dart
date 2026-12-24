/// How feedback changes the profile. Pure functions, so the rules can be
/// tested and later moved to the server unchanged.
library;

import 'outing.dart';
import 'profile.dart';

const _step = 0.5;

/// "Not for me" on a pick, with the one-tap reason.
Profile learnFromRejection(
  Profile profile,
  Pick pick,
  RejectReason reason,
  DateTime now,
) {
  switch (reason) {
    case RejectReason.tooExpensive:
      return profile.nudged(
        SignalKeys.priceSensitive,
        SignalKeys.yes,
        1,
        source: SignalSource.feedback,
        now: now,
      );
    case RejectReason.tooFar:
      return profile.nudged(
        SignalKeys.nearOnly,
        SignalKeys.yes,
        1,
        source: SignalSource.feedback,
        now: now,
      );
    case RejectReason.beenThere:
      return profile.nudged(
        SignalKeys.beenThere,
        pick.mainStop.name,
        1,
        source: SignalSource.feedback,
        now: now,
      );
    case RejectReason.notMyThing:
      var next = profile;
      for (final interest in pick.interests) {
        next = next.nudged(
          SignalKeys.interest,
          interest,
          -_step,
          source: SignalSource.feedback,
          now: now,
        );
      }
      return next;
  }
}

/// The day-after check-in. A good outing strengthens the interests it
/// served, a bad one weakens them, and the place counts as visited.
Profile learnFromReport(
  Profile profile,
  Outing outing,
  OutingReport report,
  DateTime now,
) {
  if (!report.went) return profile;
  var next = profile.nudged(
    SignalKeys.beenThere,
    outing.pick.mainStop.name,
    1,
    source: SignalSource.checkin,
    now: now,
  );
  final rating = report.rating;
  if (rating == null || rating == 3) return next;
  final delta = rating >= 4 ? _step : -_step;
  for (final interest in outing.pick.interests) {
    next = next.nudged(
      SignalKeys.interest,
      interest,
      delta,
      source: SignalSource.checkin,
      now: now,
    );
  }
  return next;
}
