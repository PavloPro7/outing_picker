import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../domain/outing.dart';
import '../../domain/profile.dart';
import '../../domain/quiz.dart';
import '../../l10n/l10n.dart';
import '../common/widgets.dart';
import '../quiz/question_view.dart';

/// The day-after question: did you go, and how was it?
class CheckinScreen extends StatefulWidget {
  const CheckinScreen({super.key, required this.outing});

  final Outing outing;

  @override
  State<CheckinScreen> createState() => _CheckinScreenState();
}

class _CheckinScreenState extends State<CheckinScreen> {
  final _spent = TextEditingController();
  bool? _went;
  int? _rating;
  NotGoneReason? _reason;
  bool _saving = false;
  bool _done = false;

  /// One quiz question the user has not seen yet, offered as an extra.
  QuizQuestion? _extra;
  Set<String> _extraAnswer = {};

  @override
  void initState() {
    super.initState();
    _extra = nextUnaskedQuestion(AppScope.read(context).profile);
  }

  @override
  void dispose() {
    _spent.dispose();
    super.dispose();
  }

  bool get _canSave => _went == false || (_went == true && _rating != null);

  Future<void> _save() async {
    final went = _went;
    if (went == null || _saving) return;
    setState(() => _saving = true);
    final app = AppScope.read(context);
    final saved = await app.report(
      widget.outing,
      OutingReport(
        went: went,
        answeredAt: app.now,
        rating: went ? _rating : null,
        spentEur: went ? int.tryParse(_spent.text.trim()) : null,
        notGoneReason: went ? null : _reason,
      ),
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      _done = saved;
    });
    if (!saved) showMessage(context, context.s.saveFailed);
  }

  Future<void> _answerExtra(List<String> values) async {
    final question = _extra;
    if (question == null) return;
    setState(() => _extra = null);
    await AppScope.read(context)
        .answer(question.id, values, source: SignalSource.followUp);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    final went = _went;
    final extra = _extra;

    if (_done) {
      final rating = _rating ?? 3;
      return Scaffold(
        appBar: AppBar(title: Text(s.checkinTitle)),
        body: StateMessage(
          icon: went == true
              ? Icons.celebration_outlined
              : Icons.thumb_up_alt_outlined,
          // "Profile updated" is only said when a fact was really saved,
          // which is the case whenever the user went.
          title: went == true ? s.checkinThanksWent : s.checkinThanksNot,
          body: went != true || rating == 3
              ? null
              : rating >= 4
              ? s.checkinMoreLikeThis
              : s.checkinLessLikeThis,
          actionLabel: s.checkinNext,
          onAction: () =>
              Navigator.of(context).popUntil((route) => route.isFirst),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(s.checkinTitle)),
      body: PageList(
        children: [
          Text(
            s.checkinQuestion(widget.outing.pick.title),
            style: theme.textTheme.headlineMedium,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              ChoiceChip(
                key: const ValueKey('went-yes'),
                label: Text(s.checkinYes),
                selected: went == true,
                onSelected: (_) => setState(() => _went = true),
              ),
              ChoiceChip(
                key: const ValueKey('went-no'),
                label: Text(s.checkinNo),
                selected: went == false,
                onSelected: (_) => setState(() => _went = false),
              ),
            ],
          ),
          if (went == true) ...[
            SectionLabel(s.checkinRating),
            Row(
              children: [
                for (var star = 1; star <= 5; star++)
                  IconButton(
                    key: ValueKey('star-$star'),
                    tooltip: s.stars(star),
                    iconSize: 36,
                    icon: Icon(
                      star <= (_rating ?? 0) ? Icons.star : Icons.star_border,
                      color: theme.colorScheme.primary,
                    ),
                    onPressed: () => setState(() => _rating = star),
                  ),
              ],
            ),
            SectionLabel(s.checkinSpent),
            TextField(
              key: const ValueKey('spent-field'),
              controller: _spent,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(5),
              ],
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.euro_outlined),
              ),
            ),
          ],
          if (went == false) ...[
            SectionLabel(s.checkinNotGone),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final reason in NotGoneReason.values)
                  ChoiceChip(
                    key: ValueKey('not-gone-${reason.name}'),
                    label: Text(s.notGoneReason(reason)),
                    selected: _reason == reason,
                    onSelected: (_) => setState(() => _reason = reason),
                  ),
              ],
            ),
          ],
          if (went != null && extra != null) ...[
            const SizedBox(height: 12),
            const Divider(),
            SectionLabel(s.checkinOneMore),
            QuestionView(
              key: ValueKey('extra-${extra.id}'),
              question: extra,
              selected: _extraAnswer,
              compact: true,
              onChanged: (next) => setState(() => _extraAnswer = next),
              onSingleAnswer: (option) => _answerExtra([option]),
            ),
            if (extra.multi)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton.tonal(
                  onPressed: _extraAnswer.isEmpty
                      ? null
                      : () => _answerExtra(_extraAnswer.toList()),
                  child: Text(s.quizContinue),
                ),
              ),
          ],
        ],
      ),
      bottomNavigationBar: BottomBar(
        children: [
          FilledButton(
            key: const ValueKey('checkin-save'),
            onPressed: _canSave && !_saving ? _save : null,
            child: Text(s.save),
          ),
        ],
      ),
    );
  }
}
