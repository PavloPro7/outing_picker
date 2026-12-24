import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../domain/quiz.dart';
import '../../domain/services.dart';
import '../../l10n/l10n.dart';
import '../common/widgets.dart';
import 'question_view.dart';

/// Asks the quiz questions the user has not seen yet, one per page.
class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  late final List<QuizQuestion> _questions;
  int _index = 0;
  int _answered = 0;
  Set<String> _selected = {};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final app = AppScope.read(context);
    final unasked = [
      for (final q in quizQuestions)
        if (!app.profile.askedQuestionIds.contains(q.id)) q,
    ];
    // Everything was asked before: this is a retake of the whole quiz.
    _questions = unasked.isEmpty ? quizQuestions : unasked;
    app.services.analytics.log(Events.quizStarted, {
      'questions': _questions.length,
    });
  }

  QuizQuestion get _question => _questions[_index];

  Future<void> _answer(List<String> values) async {
    if (_saving) return;
    setState(() => _saving = true);
    final app = AppScope.read(context);
    final saved = await app.answer(_question.id, values);
    if (!mounted) return;
    setState(() => _saving = false);
    if (!saved) {
      showMessage(context, context.s.saveFailed);
      return;
    }
    _answered++;
    _next();
  }

  Future<void> _skip() async {
    if (_saving) return;
    final app = AppScope.read(context);
    app.services.analytics.log(Events.quizSkipped, {
      'question': _question.id,
      'number': _index + 1,
    });
    await app.skip(_question.id);
    if (mounted) _next();
  }

  void _next() {
    if (_index + 1 >= _questions.length) {
      _finish();
      return;
    }
    setState(() {
      _index++;
      _selected = {};
    });
  }

  void _finish() {
    AppScope.read(context).services.analytics.log(Events.quizCompleted, {
      'answered': _answered,
      'skipped': _questions.length - _answered,
    });
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final question = _question;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.quizProgress(_index + 1, _questions.length)),
        actions: [
          TextButton(
            key: const ValueKey('quiz-skip'),
            onPressed: _saving ? null : _skip,
            child: Text(s.quizSkip),
          ),
          const SizedBox(width: 8),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: (_index + 1) / _questions.length,
            minHeight: 4,
          ),
        ),
      ),
      body: PageList(
        children: [
          const SizedBox(height: 8),
          QuestionView(
            key: ValueKey(question.id),
            question: question,
            selected: _selected,
            onChanged: (next) => setState(() => _selected = next),
            onSingleAnswer: (option) => _answer([option]),
          ),
        ],
      ),
      bottomNavigationBar: question.multi
          ? BottomBar(
              children: [
                FilledButton(
                  key: const ValueKey('quiz-continue'),
                  onPressed: _selected.isEmpty || _saving
                      ? null
                      : () => _answer(_selected.toList()),
                  child: Text(s.quizContinue),
                ),
              ],
            )
          : null,
    );
  }
}
