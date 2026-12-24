import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../domain/outing.dart';
import '../../domain/quiz.dart';
import '../../l10n/l10n.dart';
import '../common/widgets.dart';
import '../plan/plan_screen.dart';
import '../quiz/question_view.dart';
import '../wheel/wheel_screen.dart';
import 'pick_card.dart';
import 'picks_controller.dart';

/// Loading, the three picks, and every way a request can end otherwise.
class PicksScreen extends StatefulWidget {
  const PicksScreen({super.key, required this.request});

  final OutingRequest request;

  @override
  State<PicksScreen> createState() => _PicksScreenState();
}

class _PicksScreenState extends State<PicksScreen> {
  PicksController? _controller;
  Set<String> _answer = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null) return;
    final app = AppScope.read(context);
    _controller = PicksController(
      app: app,
      request: widget.request,
      languageCode: Localizations.localeOf(context).languageCode,
      stepPause: app.services.stepPause,
    )..load();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _reject(Pick pick) async {
    final s = context.s;
    final reason = await showModalBottomSheet<RejectReason>(
      context: context,
      showDragHandle: true,
      // As tall as its content, and scrolling when even that is too much
      // (small phone, large text).
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(
                  s.rejectTitle,
                  style: Theme.of(sheet).textTheme.titleLarge,
                ),
              ),
              for (final reason in RejectReason.values)
                ListTile(
                  key: ValueKey('reason-${reason.name}'),
                  title: Text(s.rejectReason(reason)),
                  onTap: () => Navigator.of(sheet).pop(reason),
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
    if (reason == null || !mounted) return;
    await _controller!.reject(pick, reason);
  }

  Future<void> _choose(Pick pick, ChosenBy by, {int? position}) async {
    final outing = await AppScope.read(context)
        .choose(_controller!.request, pick, by, position: position);
    if (!mounted) return;
    if (outing == null) {
      showMessage(context, context.s.saveFailed);
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => PlanScreen(outing: outing)),
      (route) => route.isFirst,
    );
  }

  Future<void> _spin(List<Pick> picks) async {
    final chosen = await Navigator.of(
      context,
    ).push(MaterialPageRoute<Pick>(builder: (_) => WheelScreen(picks: picks)));
    if (chosen != null && mounted) {
      await _choose(chosen, ChosenBy.wheel, position: picks.indexOf(chosen));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final controller = _controller!;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final state = controller.state;
        final request = controller.request;
        final day = MaterialLocalizations.of(context)
            .formatMediumDate(request.day);
        return Scaffold(
          appBar: AppBar(title: Text(s.picksTitle)),
          body: switch (state) {
            PicksLoading() => _LoadingView(state: state),
            PicksReady(:final picks) => PageList(
              children: [
                Text(
                  s.picksSubtitle(request.city, day, request.budgetEur),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                for (final (index, pick) in picks.indexed) ...[
                  PickCard(
                    key: ValueKey('pick-${pick.id}'),
                    pick: pick,
                    request: request,
                    onChoose: () =>
                        _choose(pick, ChosenBy.tap, position: index),
                    onReject: () => _reject(pick),
                  ),
                  const SizedBox(height: 14),
                ],
                if (picks.length > 1)
                  OutlinedButton.icon(
                    key: const ValueKey('spin-offer'),
                    icon: const Icon(Icons.casino_outlined),
                    label: Text(s.spinOffer),
                    onPressed: () => _spin(picks),
                  ),
                const SizedBox(height: 8),
                Text(
                  s.estimateNote,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const DemoNote(),
              ],
            ),
            PicksEmpty(:final reason) => StateMessage(
              icon: Icons.travel_explore_outlined,
              title: s.emptyTitle(reason, request.city),
              body: s.emptyBody(reason),
              actionLabel: reason == PicksEmptyReason.unknownCity
                  ? s.emptyUseDemoCity
                  : s.emptyChangeRequest,
              onAction: reason == PicksEmptyReason.unknownCity
                  ? () =>
                        controller.changeRequest(request.copyWith(city: 'Köln'))
                  : () => Navigator.of(context).pop(),
              secondaryLabel: reason == PicksEmptyReason.unknownCity
                  ? s.emptyChangeRequest
                  : null,
              onSecondary: () => Navigator.of(context).pop(),
            ),
            PicksFailed() => StateMessage(
              icon: Icons.cloud_off_outlined,
              title: s.failedTitle,
              body: s.failedBody,
              actionLabel: s.retry,
              onAction: controller.load,
            ),
            PicksQuestion(:final question) => _questionView(question),
          },
        );
      },
    );
  }

  Widget _questionView(QuizQuestion question) {
    final s = context.s;
    final controller = _controller!;
    return PageList(
      children: [
        Text(s.followUpIntro, style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: 16),
        QuestionView(
          key: ValueKey('follow-up-${question.id}'),
          question: question,
          selected: _answer,
          compact: true,
          onChanged: (next) => setState(() => _answer = next),
          onSingleAnswer: (option) {
            setState(() => _answer = {});
            controller.answerQuestion(question, [option]);
          },
        ),
        if (question.multi)
          FilledButton(
            key: const ValueKey('follow-up-continue'),
            onPressed: _answer.isEmpty
                ? null
                : () {
                    final values = _answer.toList();
                    setState(() => _answer = {});
                    controller.answerQuestion(question, values);
                  },
            child: Text(s.quizContinue),
          ),
        TextButton(
          key: const ValueKey('follow-up-skip'),
          onPressed: () {
            setState(() => _answer = {});
            controller.skipQuestion(question);
          },
          child: Text(s.quizSkip),
        ),
      ],
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView({required this.state});

  final PicksLoading state;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    final steps = [
      (LoadingStep.profile, s.loadingProfile),
      (LoadingStep.places, s.loadingPlaces),
      (LoadingStep.budget, s.loadingBudget),
    ];
    return PageWidth(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                state.again ? s.newPicksLoading : s.loadingTitle,
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: 24),
              for (final (step, label) in steps)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Row(
                    children: [
                      SizedBox.square(
                        dimension: 24,
                        child: step.index < state.step.index
                            ? Icon(
                                Icons.check_circle,
                                color: theme.colorScheme.primary,
                              )
                            : step == state.step
                            ? const Padding(
                                padding: EdgeInsets.all(2),
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                ),
                              )
                            : Icon(
                                Icons.circle_outlined,
                                color: theme.colorScheme.outlineVariant,
                              ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(label, style: theme.textTheme.titleMedium),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
