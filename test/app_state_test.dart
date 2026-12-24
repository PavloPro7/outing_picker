import 'package:flutter_test/flutter_test.dart';
import 'package:outing_picker/app/app_state.dart';
import 'package:outing_picker/domain/outing.dart';
import 'package:outing_picker/domain/profile.dart';
import 'package:outing_picker/domain/services.dart';

import 'fakes.dart';

Future<AppState> _app(TestServices test) async {
  final app = AppState(test.services);
  addTearDown(app.dispose);
  await app.load();
  return app;
}

void main() {
  test('a failed save puts the old profile back', () async {
    final profiles = FailingProfileRepository();
    final test = TestServices(profiles: profiles);
    final app = await _app(test);
    expect(await app.answer(SignalKeys.energy, ['easy']), isTrue);

    profiles.shouldThrow = true;
    final saved = await app.answer(SignalKeys.energy, ['full_power']);

    expect(saved, isFalse);
    expect(app.profile.value(SignalKeys.energy), 'easy');
  });

  test('choosing a pick saves one outing per day and logs how', () async {
    final test = TestServices(profile: founderProfile());
    final app = await _app(test);
    final request = sampleRequest();

    await app.choose(request, samplePick('a'), ChosenBy.tap, position: 0);
    final second = await app.choose(
      request,
      samplePick('b', badge: PickBadge.surprise),
      ChosenBy.wheel,
      position: 2,
    );

    // Choosing again for the same day replaces the first choice.
    expect(app.outings.single.pick.id, 'b');
    expect(second!.chosenBy, ChosenBy.wheel);
    expect((await test.outings.load()).single.pick.id, 'b');
    final event = test.analytics.events.lastWhere(
      (e) => e.name == Events.pickChosen,
    );
    expect(event.props, {
      'pick': 'b',
      'by': 'wheel',
      'badge': 'surprise',
      'position': 2,
    });
  });

  test('the check-in is due the day after, and only until answered', () async {
    final test = TestServices(profile: founderProfile());
    final app = await _app(test);
    final outing = await app.choose(
      sampleRequest(),
      samplePick('a'),
      ChosenBy.tap,
    );
    expect(app.dueCheckin, isNull);
    expect(app.upcoming!.id, outing!.id);

    // Sunday morning, the day after the outing.
    test.clock.advance(DateTime(2026, 12, 13, 9).difference(test.clock.now()));
    expect(app.dueCheckin!.id, outing.id);
    expect(app.upcoming, isNull);

    final saved = await app.report(
      outing,
      OutingReport(went: true, answeredAt: app.now, rating: 5, spentEur: 95),
    );

    expect(saved, isTrue);
    expect(app.dueCheckin, isNull);
    expect(app.outings.single.report!.spentEur, 95);
    expect(app.profile.values(SignalKeys.beenThere), ['Place a']);
    expect(test.analytics.count(Events.checkinAnswered), 1);
    expect(test.analytics.count(Events.outingWent), 1);
  });

  test('"did not go" logs the reason and teaches nothing', () async {
    final test = TestServices(profile: founderProfile());
    final app = await _app(test);
    final before = app.profile;
    final outing = await app.choose(
      sampleRequest(),
      samplePick('a'),
      ChosenBy.tap,
    );

    await app.report(
      outing!,
      OutingReport(
        went: false,
        answeredAt: app.now,
        notGoneReason: NotGoneReason.weather,
      ),
    );

    final event = test.analytics.events.lastWhere(
      (e) => e.name == Events.checkinAnswered,
    );
    expect(event.props, {'went': false, 'reason': 'weather'});
    expect(test.analytics.count(Events.outingWent), 0);
    expect(app.profile.signals, before.signals);
  });

  test('"delete my data" removes the profile and every outing', () async {
    final test = TestServices(profile: founderProfile());
    final app = await _app(test);
    await app.choose(sampleRequest(), samplePick('a'), ChosenBy.tap);
    app.rememberRequest(sampleRequest());

    expect(await app.deleteEverything(), isTrue);

    expect(app.profile.isEmpty, isTrue);
    expect(app.outings, isEmpty);
    expect(app.lastRequest, isNull);
    expect((await test.profiles.load()).isEmpty, isTrue);
    expect(await test.outings.load(), isEmpty);
    expect(test.analytics.count(Events.dataDeleted), 1);
  });
}
