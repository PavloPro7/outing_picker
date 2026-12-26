import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:outing_picker/data/supabase/profile_json.dart';
import 'package:outing_picker/domain/profile.dart';

void main() {
  final morning = DateTime(2026, 12, 26, 9, 30, 15, 123, 456);

  final profile = Profile(
    signals: [
      ProfileSignal(
        key: 'interest',
        value: 'games_tech',
        source: SignalSource.quiz,
        updatedAt: morning,
      ),
      ProfileSignal(
        key: 'interest',
        value: 'sport_action',
        source: SignalSource.feedback,
        updatedAt: morning.add(const Duration(minutes: 1)),
        weight: 1.2000000000000002,
      ),
      ProfileSignal(
        key: 'company',
        value: 'partner',
        source: SignalSource.followUp,
        updatedAt: morning,
        weight: 0,
      ),
      ProfileSignal(
        key: 'been_there',
        value: 'Hohenzollernbrücke & Rheinboulevard',
        source: SignalSource.checkin,
        updatedAt: morning,
      ),
    ],
    notes: [
      ProfileNote(
        id: 'note-2',
        text: 'Ruhige Orte, bitte.',
        updatedAt: morning,
      ),
      ProfileNote(
        id: 'note-1',
        text: 'Games first',
        updatedAt: morning,
        replacesKey: 'interest',
      ),
    ],
    askedQuestionIds: const {'interest', 'dealbreaker', 'company'},
  );

  /// What the server sends back: the same JSON after a trip through text.
  Object? overTheWire(Profile p) => jsonDecode(jsonEncode(profileToJson(p)));

  test('a profile comes back the same after a trip to the server', () {
    final back = profileFromJson(overTheWire(profile));

    expect(back.signals.map((s) => (s.key, s.value, s.weight, s.source)), [
      for (final s in profile.signals) (s.key, s.value, s.weight, s.source),
    ]);
    expect(back.notes.map((n) => (n.id, n.text, n.replacesKey)), [
      for (final n in profile.notes) (n.id, n.text, n.replacesKey),
    ]);
    expect(back.askedQuestionIds, profile.askedQuestionIds);
    for (var i = 0; i < profile.signals.length; i++) {
      expect(back.signals[i].updatedAt, profile.signals[i].updatedAt);
    }
    expect(back.notes.first.updatedAt, morning);
  });

  test('uses the names and the shape the database functions expect', () {
    final json = profileToJson(profile);

    expect(json.keys, ['signals', 'notes', 'asked']);
    final signals = json['signals']! as List;
    expect(signals.map((s) => (s as Map)['source']), [
      'quiz',
      'feedback',
      'follow_up',
      'checkin',
    ]);
    expect((signals.first as Map).keys, [
      'key',
      'value',
      'weight',
      'source',
      'updated_at',
    ]);
    expect(((json['notes']! as List).first as Map).keys, [
      'id',
      'text',
      'replaces_key',
      'updated_at',
    ]);
    expect(json['asked'], ['company', 'dealbreaker', 'interest']);
  });

  test('sends times in UTC and shows them in local time again', () {
    final sent = (profileToJson(profile)['signals']! as List).first as Map;
    final text = sent['updated_at'] as String;

    expect(text, endsWith('Z'));
    expect(DateTime.parse(text).isAtSameMomentAs(morning), isTrue);
    expect(
      profileFromJson(overTheWire(profile)).signals.first.updatedAt.isUtc,
      isFalse,
    );
  });

  test('reads the times the database writes', () {
    final back = profileFromJson({
      'signals': [
        {
          'key': 'food',
          'value': 'special_places',
          'weight': 1,
          'source': 'quiz',
          'updated_at': '2026-12-26T09:01:00.123456+00:00',
        },
      ],
      'notes': <Object?>[],
      'asked': <Object?>[],
    });

    expect(
      back.signals.single.updatedAt.isAtSameMomentAs(
        DateTime.utc(2026, 12, 26, 9, 1, 0, 123, 456),
      ),
      isTrue,
    );
    expect(back.signals.single.weight, 1.0);
  });

  test('an empty stored profile is an empty profile', () {
    expect(profileFromJson(const <String, Object?>{}).isEmpty, isTrue);
    expect(
      profileFromJson({'signals': null, 'notes': null, 'asked': null}).isEmpty,
      isTrue,
    );
    expect(profileFromJson(overTheWire(const Profile())).isEmpty, isTrue);
  });

  test('a source this version does not know is read as feedback', () {
    final back = profileFromJson({
      'signals': [
        {
          'key': 'interest',
          'value': 'strategy',
          'weight': 2,
          'source': 'rpg_tasks',
          'updated_at': '2026-12-26T09:00:00Z',
        },
      ],
    });

    expect(back.signals.single.source, SignalSource.feedback);
    expect(back.signals.single.weight, 2.0);
  });

  test('refuses what is not a stored profile', () {
    final broken = <Object?>[
      'text',
      [1, 2],
      {'signals': 'nope'},
      {
        'signals': [1],
      },
      {
        'signals': [
          {'key': 'a', 'value': 'b', 'weight': 'heavy', 'source': 'quiz'},
        ],
      },
      {
        'signals': [
          {'key': 'a', 'value': 'b', 'weight': 1, 'source': 'quiz'},
        ],
      },
      {
        'signals': [
          {
            'key': 'a',
            'value': 'b',
            'weight': 1,
            'source': 'quiz',
            'updated_at': 'yesterday',
          },
        ],
      },
      {
        'notes': [
          {'id': 'n', 'updated_at': '2026-12-26T09:00:00Z'},
        ],
      },
      {
        'asked': [1],
      },
    ];
    for (final json in broken) {
      expect(
        () => profileFromJson(json),
        throwsFormatException,
        reason: '$json',
      );
    }
  });
}
