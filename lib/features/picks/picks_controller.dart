import 'package:flutter/foundation.dart';

import '../../app/app_state.dart';
import '../../domain/outing.dart';
import '../../domain/profile.dart';
import '../../domain/quiz.dart';
import '../../domain/services.dart';

enum LoadingStep { profile, places, budget }

/// What the picks screen shows. Every state has exactly one rendering.
sealed class PicksState {
  const PicksState();
}

class PicksLoading extends PicksState {
  const PicksLoading(this.step, {this.again = false});

  final LoadingStep step;

  /// True when new picks are loaded after all three were turned down.
  final bool again;
}

class PicksReady extends PicksState {
  const PicksReady(this.picks);

  /// The picks the user has not turned down. Never empty.
  final List<Pick> picks;
}

class PicksEmpty extends PicksState {
  const PicksEmpty(this.reason);

  final PicksEmptyReason reason;
}

/// The engine could not answer. The request is kept and can be retried.
class PicksFailed extends PicksState {
  const PicksFailed();
}

/// All picks were turned down twice: one profile question comes first.
class PicksQuestion extends PicksState {
  const PicksQuestion(this.question);

  final QuizQuestion question;
}

/// Runs one request: loads picks, takes rejections, loads again.
class PicksController extends ChangeNotifier {
  PicksController({
    required this.app,
    required this._request,
    required this.languageCode,
    this.stepPause = const Duration(milliseconds: 500),
  });

  final AppState app;
  final String languageCode;

  /// How long the two quick loading steps stay visible.
  final Duration stepPause;

  OutingRequest _request;
  PicksState _state = const PicksLoading(LoadingStep.profile);
  List<Pick> _picks = const [];
  final Set<String> _seen = {};
  int _roundsTurnedDown = 0;
  bool _disposed = false;

  OutingRequest get request => _request;
  PicksState get state => _state;

  Analytics get _analytics => app.services.analytics;

  Future<void> load({bool again = false}) async {
    _set(PicksLoading(LoadingStep.profile, again: again));
    _analytics.log(Events.picksRequested, {
      'city': _request.city,
      'budget': _request.budgetEur,
      'people': _request.people,
      'stops': _request.stops,
      'again': again,
    });
    final profile = app.profile;
    await _pause();
    if (_disposed) return;

    _set(PicksLoading(LoadingStep.places, again: again));
    final PickSet answer;
    try {
      answer = await app.services.picks.picks(
        PickQuery(
          request: _request,
          profile: profile,
          languageCode: languageCode,
          now: app.now,
          excludePickIds: {..._seen},
        ),
      );
    } on PicksUnavailableException {
      if (_disposed) return;
      _analytics.log(Events.picksFailed);
      _set(const PicksFailed());
      return;
    }
    // The answer can arrive after the screen was closed. Nothing was shown
    // then, so nothing is logged either.
    if (_disposed) return;

    _set(PicksLoading(LoadingStep.budget, again: again));
    await _pause();
    if (_disposed) return;
    // The app checks the cap itself, whatever the engine claims.
    final fitting = [
      for (final pick in answer.picks)
        if (BudgetCheck.of(pick, _request).fits) pick,
    ];
    if (fitting.isEmpty) {
      final reason = answer.emptyReason ?? PicksEmptyReason.budgetTooLow;
      _analytics.log(Events.picksEmpty, {'reason': reason.name});
      _set(PicksEmpty(reason));
      return;
    }
    _picks = fitting;
    _seen.addAll(fitting.map((p) => p.id));
    _analytics.log(Events.picksShown, {
      'picks': [for (final p in fitting) p.id],
    });
    _set(PicksReady(List.unmodifiable(_picks)));
  }

  /// "Not for me": the profile learns from [reason] and the card goes away.
  /// When no card is left, new picks load once; after that a question comes.
  Future<void> reject(Pick pick, RejectReason reason) async {
    await app.reject(pick, reason);
    _picks = [..._picks.where((p) => p.id != pick.id)];
    if (_picks.isNotEmpty) {
      _set(PicksReady(List.unmodifiable(_picks)));
      return;
    }
    _roundsTurnedDown++;
    if (_roundsTurnedDown == 1) {
      await load(again: true);
      return;
    }
    final question =
        nextUnaskedQuestion(app.profile) ??
        quizQuestionById(SignalKeys.interest)!;
    _set(PicksQuestion(question));
  }

  Future<void> answerQuestion(
    QuizQuestion question,
    List<String> values,
  ) async {
    await app.answer(question.id, values, source: SignalSource.followUp);
    await load(again: true);
  }

  Future<void> skipQuestion(QuizQuestion question) async {
    await app.skip(question.id);
    await load(again: true);
  }

  /// Starts over with a changed request, for example another city.
  Future<void> changeRequest(OutingRequest request) {
    _request = request;
    app.rememberRequest(request);
    _seen.clear();
    _roundsTurnedDown = 0;
    return load();
  }

  Future<void> _pause() async {
    if (stepPause > Duration.zero) await Future<void>.delayed(stepPause);
  }

  void _set(PicksState next) {
    if (_disposed) return;
    _state = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
