import 'package:material_ui/material_ui.dart';

import '../../domain/quiz.dart';
import '../../l10n/l10n.dart';

/// One quiz question with its answers. A single-answer question reports the
/// answer on the first tap; a multi-answer question collects taps and
/// reports them through [onChanged], so the screen can show a Continue button.
class QuestionView extends StatelessWidget {
  const QuestionView({
    super.key,
    required this.question,
    required this.selected,
    required this.onChanged,
    this.onSingleAnswer,
    this.compact = false,
  });

  final QuizQuestion question;
  final Set<String> selected;
  final ValueChanged<Set<String>> onChanged;

  /// Called with the answer of a single-answer question.
  final ValueChanged<String>? onSingleAnswer;

  /// Smaller headline, for a question shown inside another screen.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          s.question(question.id),
          style: compact
              ? theme.textTheme.titleLarge
              : theme.textTheme.headlineMedium,
        ),
        if (question.multi) ...[
          const SizedBox(height: 6),
          Text(
            s.quizPickAll,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: 16),
        for (final option in question.options)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _OptionTile(
              key: ValueKey('option-${question.id}-$option'),
              label: s.option(question.id, option),
              selected: selected.contains(option),
              multi: question.multi,
              onTap: () {
                if (question.multi) {
                  final next = {...selected};
                  if (!next.remove(option)) next.add(option);
                  onChanged(next);
                } else {
                  onChanged({option});
                  onSingleAnswer?.call(option);
                }
              },
            ),
          ),
      ],
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    super.key,
    required this.label,
    required this.selected,
    required this.multi,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool multi;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final radius = BorderRadius.circular(16);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? scheme.primaryContainer : scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? scheme.primary : scheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: selected
                            ? scheme.onPrimaryContainer
                            : scheme.onSurface,
                      ),
                    ),
                  ),
                  if (multi)
                    Icon(
                      selected
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      color: selected ? scheme.primary : scheme.outline,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
