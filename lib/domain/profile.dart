/// What the app believes about the user. Pure data and pure functions: no
/// Flutter and no storage. A repository persists a whole [Profile].
library;

/// Where a signal came from. Later stages add more sources (RPG Tasks).
enum SignalSource { quiz, followUp, feedback, checkin }

/// Signal keys. The ids of the quiz questions double as keys.
abstract final class SignalKeys {
  static const interest = 'interest';
  static const energy = 'energy';
  static const crowds = 'crowds';
  static const company = 'company';
  static const novelty = 'novelty';
  static const food = 'food';
  static const transport = 'transport';
  static const dealbreaker = 'dealbreaker';

  /// Learned from "too expensive" feedback. Value is always [yes].
  static const priceSensitive = 'price_sensitive';

  /// Learned from "too far" feedback. Value is always [yes].
  static const nearOnly = 'near_only';

  /// Learned from "been there" feedback and check-ins. Value is a place name.
  static const beenThere = 'been_there';

  static const yes = 'yes';
}

/// One thing the app believes, for example key `interest`, value `games_tech`.
class ProfileSignal {
  const ProfileSignal({
    required this.key,
    required this.value,
    required this.source,
    required this.updatedAt,
    this.weight = 1,
  });

  final String key;
  final String value;
  final SignalSource source;

  /// Signals lose weight with age in a later stage, so every one is dated.
  final DateTime updatedAt;

  /// 0 means "not any more", 1 is a plain answer, up to [maxWeight].
  final double weight;

  static const maxWeight = 3.0;
}

/// A sentence the user wrote or reworded by hand. It beats every signal.
class ProfileNote {
  const ProfileNote({
    required this.id,
    required this.text,
    required this.updatedAt,
    this.replacesKey,
  });

  final String id;
  final String text;
  final DateTime updatedAt;

  /// The signal key whose sentence this note rewords, or null for a free note.
  final String? replacesKey;
}

class Profile {
  const Profile({
    this.signals = const [],
    this.notes = const [],
    this.askedQuestionIds = const {},
  });

  final List<ProfileSignal> signals;
  final List<ProfileNote> notes;

  /// Quiz questions the user has already answered or skipped.
  final Set<String> askedQuestionIds;

  bool get isEmpty =>
      signals.isEmpty && notes.isEmpty && askedQuestionIds.isEmpty;

  /// Values stored under [key], strongest first. Weight 0 is left out.
  List<String> values(String key) {
    final matches = signals.where((s) => s.key == key && s.weight > 0).toList()
      ..sort((a, b) => b.weight.compareTo(a.weight));
    return [for (final s in matches) s.value];
  }

  String? value(String key) => values(key).firstOrNull;

  bool has(String key, String value) => weight(key, value) > 0;

  double weight(String key, String value) {
    for (final s in signals) {
      if (s.key == key && s.value == value) return s.weight;
    }
    return 0;
  }

  /// An answered question: replaces everything under [key] with [values].
  Profile withAnswer(
    String key,
    Iterable<String> values, {
    required SignalSource source,
    required DateTime now,
  }) {
    return Profile(
      signals: [
        ...signals.where((s) => s.key != key),
        for (final v in values)
          ProfileSignal(key: key, value: v, source: source, updatedAt: now),
      ],
      notes: notes,
      askedQuestionIds: {...askedQuestionIds, key},
    );
  }

  /// A question that was shown and skipped.
  Profile withQuestionAsked(String questionId) => Profile(
    signals: signals,
    notes: notes,
    askedQuestionIds: {...askedQuestionIds, questionId},
  );

  /// Adds [delta] to the weight of [key]/[value], creating it when missing.
  Profile nudged(
    String key,
    String value,
    double delta, {
    required SignalSource source,
    required DateTime now,
  }) {
    final next = (weight(key, value) + delta).clamp(
      0.0,
      ProfileSignal.maxWeight,
    );
    return Profile(
      signals: [
        ...signals.where((s) => !(s.key == key && s.value == value)),
        ProfileSignal(
          key: key,
          value: value,
          source: source,
          updatedAt: now,
          weight: next,
        ),
      ],
      notes: notes,
      askedQuestionIds: askedQuestionIds,
    );
  }

  /// Forgets everything under [key], including a note that reworded it.
  Profile withoutKey(String key) => Profile(
    signals: [...signals.where((s) => s.key != key)],
    notes: [...notes.where((n) => n.replacesKey != key)],
    askedQuestionIds: askedQuestionIds,
  );

  /// Adds [note]. It replaces a note with the same id or the same key.
  Profile withNote(ProfileNote note) => Profile(
    signals: signals,
    notes: [
      ...notes.where(
        (n) =>
            n.id != note.id &&
            (note.replacesKey == null || n.replacesKey != note.replacesKey),
      ),
      note,
    ],
    askedQuestionIds: askedQuestionIds,
  );

  Profile withoutNote(String id) => Profile(
    signals: signals,
    notes: [...notes.where((n) => n.id != id)],
    askedQuestionIds: askedQuestionIds,
  );
}
