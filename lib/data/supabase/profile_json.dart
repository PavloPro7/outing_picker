/// The profile as the JSON object that the database functions load_profile
/// and save_profile exchange (see supabase/migrations). Pure Dart.
library;

import '../../domain/profile.dart';

const _sourceNames = {
  SignalSource.quiz: 'quiz',
  SignalSource.followUp: 'follow_up',
  SignalSource.feedback: 'feedback',
  SignalSource.checkin: 'checkin',
};

Map<String, Object?> profileToJson(Profile profile) => {
  'signals': [
    for (final signal in profile.signals)
      {
        'key': signal.key,
        'value': signal.value,
        'weight': signal.weight,
        'source': _sourceNames[signal.source],
        'updated_at': signal.updatedAt.toUtc().toIso8601String(),
      },
  ],
  'notes': [
    for (final note in profile.notes)
      {
        'id': note.id,
        'text': note.text,
        'replaces_key': note.replacesKey,
        'updated_at': note.updatedAt.toUtc().toIso8601String(),
      },
  ],
  'asked': profile.askedQuestionIds.toList()..sort(),
};

/// Throws [FormatException] when [json] is not a stored profile.
Profile profileFromJson(Object? json) {
  if (json is! Map) {
    throw const FormatException('The stored profile is not an object.');
  }
  return Profile(
    signals: [for (final item in _list(json['signals'])) _signal(item)],
    notes: [for (final item in _list(json['notes'])) _note(item)],
    askedQuestionIds: {for (final id in _list(json['asked'])) _text(id)},
  );
}

ProfileSignal _signal(Object? json) {
  if (json is! Map) throw const FormatException('A signal is not an object.');
  final weight = json['weight'];
  if (weight is! num) throw const FormatException('A weight is not a number.');
  final source = json['source'];
  return ProfileSignal(
    key: _text(json['key']),
    value: _text(json['value']),
    weight: weight.toDouble(),
    // A source this version does not know yet (the server knows more than
    // the app) is read as feedback rather than making the profile unreadable.
    source: _sourceNames.entries
        .firstWhere(
          (entry) => entry.value == source,
          orElse: () => const MapEntry(SignalSource.feedback, 'feedback'),
        )
        .key,
    updatedAt: _time(json['updated_at']),
  );
}

ProfileNote _note(Object? json) {
  if (json is! Map) throw const FormatException('A note is not an object.');
  final replacesKey = json['replaces_key'];
  return ProfileNote(
    id: _text(json['id']),
    text: _text(json['text']),
    replacesKey: replacesKey == null ? null : _text(replacesKey),
    updatedAt: _time(json['updated_at']),
  );
}

List<Object?> _list(Object? json) {
  if (json == null) return const [];
  if (json is! List) throw const FormatException('Expected a list.');
  return json;
}

String _text(Object? json) {
  if (json is! String) throw const FormatException('Expected a text.');
  return json;
}

/// The database answers in UTC; the app works in the phone's local time.
DateTime _time(Object? json) => DateTime.parse(_text(json)).toLocal();
