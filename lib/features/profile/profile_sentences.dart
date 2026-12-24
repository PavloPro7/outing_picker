import '../../domain/profile.dart';
import '../../l10n/app_strings.dart';

/// One line on the profile page.
class ProfileSentence {
  const ProfileSentence({
    required this.text,
    this.signalKey,
    this.noteId,
    this.edited = false,
  });

  final String text;

  /// The signal key this sentence stands for, or null for a free note.
  final String? signalKey;

  /// The id of the note behind this sentence, when the user wrote it.
  final String? noteId;

  /// True when the user wrote or reworded the sentence.
  final bool edited;
}

/// Turns the profile into plain sentences, in a fixed order. A sentence the
/// user reworded replaces the generated one for the same signal key.
List<ProfileSentence> profileSentences(Profile profile, AppStrings s) {
  final sentences = <ProfileSentence>[];

  void add(String key, String? generated) {
    final note = profile.notes.where((n) => n.replacesKey == key).firstOrNull;
    if (note != null) {
      sentences.add(
        ProfileSentence(
          text: note.text,
          signalKey: key,
          noteId: note.id,
          edited: true,
        ),
      );
    } else if (generated != null) {
      sentences.add(ProfileSentence(text: generated, signalKey: key));
    }
  }

  List<String> shorts(String key) => [
    for (final value in profile.values(key)) s.short(key, value),
  ];

  final interests = shorts(SignalKeys.interest);
  add(
    SignalKeys.interest,
    interests.isEmpty ? null : s.profileInterests(interests),
  );
  for (final key in const [
    SignalKeys.energy,
    SignalKeys.novelty,
    SignalKeys.crowds,
    SignalKeys.company,
    SignalKeys.food,
    SignalKeys.transport,
  ]) {
    final value = profile.value(key);
    add(key, value == null ? null : s.sentenceTexts['$key.$value']);
  }
  final dealbreakers = shorts(SignalKeys.dealbreaker);
  add(
    SignalKeys.dealbreaker,
    dealbreakers.isEmpty ? null : s.profileDealbreakers(dealbreakers),
  );
  add(
    SignalKeys.priceSensitive,
    profile.has(SignalKeys.priceSensitive, SignalKeys.yes)
        ? s.profilePriceSensitive
        : null,
  );
  add(
    SignalKeys.nearOnly,
    profile.has(SignalKeys.nearOnly, SignalKeys.yes) ? s.profileNearOnly : null,
  );
  final visited = profile.values(SignalKeys.beenThere);
  add(
    SignalKeys.beenThere,
    visited.isEmpty ? null : s.profileBeenThere(visited),
  );

  for (final note in profile.notes) {
    if (note.replacesKey == null) {
      sentences.add(
        ProfileSentence(text: note.text, noteId: note.id, edited: true),
      );
    }
  }
  return sentences;
}
