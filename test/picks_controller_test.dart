import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:outing_picker/app/app_state.dart';
import 'package:outing_picker/domain/outing.dart';
import 'package:outing_picker/domain/profile.dart';
import 'package:outing_picker/domain/services.dart';
import 'package:outing_picker/features/picks/picks_controller.dart';

import 'fakes.dart';

Future<(PicksController, TestServices)> _start(
  FakePickService engine, {
  Profile? profile,
  int budgetEur = 200,
}) async {
  final test = TestServices(
    picks: engine,
    profile: profile ?? founderProfile(),
  );
  final app = AppState(test.services);
  await app.load();
  final controller = PicksController(
    app: app,
    request: sampleRequest(budgetEur: budgetEur),
    languageCode: 'en',
    stepPause: Duration.zero,
  );
  addTearDown(controller.dispose);
  addTearDown(app.dispose);
  return (controller, test);
}

List<String> _shown(PicksController controller) => [
  for (final pick in (controller.state as PicksReady).picks) pick.id,
];

void main() {
  test('loads three picks and logs the funnel events', () async {
    final engine = FakePickService([
      pickSet(['a', 'b', 'c']),
    ]);
    final (controller, test) = await _start(engine);
    final states = <PicksState>[];
    controller.addListener(() => states.add(controller.state));

    await controller.load();

    expect(_shown(controller), ['a', 'b', 'c']);
    // The three loading steps were all shown on the way.
    expect([
      for (final state in states)
        if (state is PicksLoading) state.step,
    ], LoadingStep.values);
    expect(test.analytics.count(Events.picksRequested), 1);
    expect(test.analytics.count(Events.picksShown), 1);
    expect(engine.queries.single.excludePickIds, isEmpty);
    expect(engine.queries.single.languageCode, 'en');
    expect(engine.queries.single.now, wednesday);
  });

  test('checks the cap itself, whatever the engine sends', () async {
    final engine = FakePickService([
      PickSet([
        samplePick('fits', maxEur: 200),
        samplePick('over', maxEur: 201),
      ], languageCode: 'en'),
    ]);
    final (controller, _) = await _start(engine);

    await controller.load();

    expect(_shown(controller), ['fits']);
  });

  test('shows "budget too low" when nothing the engine sent fits', () async {
    final engine = FakePickService([
      PickSet([samplePick('over', maxEur: 500)], languageCode: 'en'),
    ]);
    final (controller, test) = await _start(engine);

    await controller.load();

    expect(
      (controller.state as PicksEmpty).reason,
      PicksEmptyReason.budgetTooLow,
    );
    expect(test.analytics.count(Events.picksEmpty), 1);
    expect(test.analytics.count(Events.picksShown), 0);
  });

  test('passes on why the engine has nothing', () async {
    final engine = FakePickService([
      const PickSet.empty(PicksEmptyReason.unknownCity, languageCode: 'en'),
    ]);
    final (controller, _) = await _start(engine);

    await controller.load();

    expect(
      (controller.state as PicksEmpty).reason,
      PicksEmptyReason.unknownCity,
    );
  });

  test('an outage keeps the request, and trying again works', () async {
    final engine = FakePickService([
      pickSet(['a', 'b', 'c']),
    ])..shouldThrow = true;
    final (controller, test) = await _start(engine);

    await controller.load();
    expect(controller.state, isA<PicksFailed>());
    expect(test.analytics.count(Events.picksFailed), 1);

    engine.shouldThrow = false;
    await controller.load();
    expect(_shown(controller), ['a', 'b', 'c']);
    expect(controller.request.budgetEur, 200);
  });

  test('"not for me" removes the card and teaches the profile', () async {
    final engine = FakePickService([
      pickSet(['a', 'b', 'c']),
    ]);
    final (controller, test) = await _start(engine);
    await controller.load();
    final picks = (controller.state as PicksReady).picks;

    await controller.reject(picks[1], RejectReason.tooExpensive);

    expect(_shown(controller), ['a', 'c']);
    expect(test.analytics.count(Events.pickRejected), 1);
    expect(
      controller.app.profile.has(SignalKeys.priceSensitive, SignalKeys.yes),
      isTrue,
    );
    // No new request was sent for a single rejection.
    expect(engine.queries, hasLength(1));
  });

  test(
    'all three turned down: new picks once, then one question first',
    () async {
      final engine = FakePickService([
        pickSet(['a', 'b', 'c']),
        pickSet(['d', 'e', 'f']),
        pickSet(['g', 'h', 'i']),
      ]);
      final (controller, _) = await _start(engine);
      await controller.load();

      for (final pick in [...(controller.state as PicksReady).picks]) {
        await controller.reject(pick, RejectReason.beenThere);
      }
      // Round one: new picks load by themselves, without the old ones.
      expect(_shown(controller), ['d', 'e', 'f']);
      expect(engine.queries.last.excludePickIds, {'a', 'b', 'c'});

      for (final pick in [...(controller.state as PicksReady).picks]) {
        await controller.reject(pick, RejectReason.beenThere);
      }
      // Round two: a question comes first. The founder has answered
      // interest and energy, so it is the deal-breaker question.
      final question = (controller.state as PicksQuestion).question;
      expect(question.id, SignalKeys.dealbreaker);
      expect(engine.queries, hasLength(2));

      await controller.answerQuestion(question, ['queues']);
      expect(_shown(controller), ['g', 'h', 'i']);
      expect(engine.queries.last.excludePickIds, {
        'a',
        'b',
        'c',
        'd',
        'e',
        'f',
      });
      expect(
        engine.queries.last.profile.has(SignalKeys.dealbreaker, 'queues'),
        isTrue,
      );
    },
  );

  test('skipping the follow-up question still loads new picks', () async {
    final engine = FakePickService([
      pickSet(['a']),
      pickSet(['b']),
      pickSet(['c']),
    ]);
    final (controller, _) = await _start(engine);
    await controller.load();
    await controller.reject(
      (controller.state as PicksReady).picks.single,
      RejectReason.notMyThing,
    );
    await controller.reject(
      (controller.state as PicksReady).picks.single,
      RejectReason.notMyThing,
    );
    final question = (controller.state as PicksQuestion).question;

    await controller.skipQuestion(question);

    expect(_shown(controller), ['c']);
    expect(controller.app.profile.askedQuestionIds, contains(question.id));
  });

  test('says "nothing left" when the reload finds no more plans', () async {
    final engine = FakePickService([
      pickSet(['a']),
    ]); // the fake answers "nothing left" after its script
    final (controller, _) = await _start(engine);
    await controller.load();

    await controller.reject(
      (controller.state as PicksReady).picks.single,
      RejectReason.notMyThing,
    );

    expect(
      (controller.state as PicksEmpty).reason,
      PicksEmptyReason.nothingLeft,
    );
  });

  test('a changed request starts over and forgets what was seen', () async {
    final engine = FakePickService([
      const PickSet.empty(PicksEmptyReason.unknownCity, languageCode: 'en'),
      pickSet(['a', 'b', 'c']),
    ]);
    final (controller, _) = await _start(engine);
    await controller.load();

    await controller.changeRequest(controller.request.copyWith(city: 'Köln'));

    expect(_shown(controller), ['a', 'b', 'c']);
    expect(engine.queries.last.request.city, 'Köln');
    expect(controller.app.lastRequest!.city, 'Köln');
  });

  test('an answer that arrives after the screen closed is dropped', () async {
    final engine = FakePickService([
      pickSet(['a', 'b', 'c']),
    ])..gate = Completer<void>();
    final test = TestServices(picks: engine, profile: founderProfile());
    final app = AppState(test.services);
    await app.load();
    addTearDown(app.dispose);
    final controller = PicksController(
      app: app,
      request: sampleRequest(),
      languageCode: 'en',
      stepPause: Duration.zero,
    );

    final loading = controller.load();
    await Future<void>.delayed(Duration.zero);
    expect(engine.queries, hasLength(1));
    controller.dispose(); // the user left the screen

    engine.gate!.complete();
    await loading; // must not throw "used after being disposed"

    expect(controller.state, isA<PicksLoading>());
    expect(test.analytics.count(Events.picksShown), 0);
  });

  test('an outage after the screen closed is dropped too', () async {
    final engine = FakePickService()
      ..gate = Completer<void>()
      ..shouldThrow = true;
    final test = TestServices(picks: engine, profile: founderProfile());
    final app = AppState(test.services);
    await app.load();
    addTearDown(app.dispose);
    final controller = PicksController(
      app: app,
      request: sampleRequest(),
      languageCode: 'en',
      stepPause: Duration.zero,
    );

    final loading = controller.load();
    await Future<void>.delayed(Duration.zero);
    controller.dispose();
    engine.gate!.complete();
    await loading;

    expect(test.analytics.count(Events.picksFailed), 0);
  });
}
