import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../domain/profile.dart';
import '../../domain/quiz.dart';
import '../../l10n/l10n.dart';
import '../common/widgets.dart';
import '../quiz/quiz_screen.dart';
import 'profile_sentences.dart';

/// What the app believes about the user, in plain sentences. Every
/// sentence can be reworded or removed.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<String?> _askText(BuildContext context, {String initial = ''}) =>
      showDialog<String>(
        context: context,
        builder: (_) => _SentenceDialog(initial: initial),
      );

  Future<void> _save(BuildContext context, Profile next) async {
    final saved = await AppScope.read(context).saveProfile(next);
    if (!saved && context.mounted) showMessage(context, context.s.saveFailed);
  }

  Future<void> _edit(BuildContext context, ProfileSentence sentence) async {
    final app = AppScope.read(context);
    final text = await _askText(context, initial: sentence.text);
    if (text == null || text.isEmpty || !context.mounted) return;
    await _save(
      context,
      app.profile.withNote(
        ProfileNote(
          id: sentence.noteId ?? 'note-${app.now.microsecondsSinceEpoch}',
          text: text,
          updatedAt: app.now,
          replacesKey: sentence.signalKey,
        ),
      ),
    );
  }

  Future<void> _add(BuildContext context) async {
    final app = AppScope.read(context);
    final text = await _askText(context);
    if (text == null || text.isEmpty || !context.mounted) return;
    await _save(
      context,
      app.profile.withNote(
        ProfileNote(
          id: 'note-${app.now.microsecondsSinceEpoch}',
          text: text,
          updatedAt: app.now,
        ),
      ),
    );
  }

  Future<void> _remove(BuildContext context, ProfileSentence sentence) async {
    final s = context.s;
    final app = AppScope.read(context);
    final before = app.profile;
    final key = sentence.signalKey;
    final after = key != null
        ? before.withoutKey(key)
        : before.withoutNote(sentence.noteId!);
    await _save(context, after);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(s.profileRemoved),
          action: SnackBarAction(
            label: s.undo,
            onPressed: () => app.saveProfile(before),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    final app = AppScope.watch(context);
    final sentences = profileSentences(app.profile, s);
    final open = quizQuestions
        .where((q) => !app.profile.askedQuestionIds.contains(q.id))
        .length;

    void openQuiz() =>
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => const QuizScreen()));

    return Scaffold(
      appBar: AppBar(title: Text(s.profileTitle)),
      body: PageList(
        children: [
          Text(
            sentences.isEmpty ? s.profileEmpty : s.profileIntro,
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 12),
          for (final sentence in sentences)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 6, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              sentence.text,
                              style: theme.textTheme.titleMedium,
                            ),
                            if (sentence.edited)
                              Text(
                                s.profileEdited,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        key: ValueKey(
                          'edit-${sentence.signalKey ?? sentence.noteId}',
                        ),
                        tooltip: s.profileEdit,
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _edit(context, sentence),
                      ),
                      IconButton(
                        key: ValueKey(
                          'remove-${sentence.signalKey ?? sentence.noteId}',
                        ),
                        tooltip: s.profileRemove,
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _remove(context, sentence),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const ValueKey('profile-add'),
              icon: const Icon(Icons.add),
              label: Text(s.profileAdd),
              onPressed: () => _add(context),
            ),
          ),
          if (open > 0) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.quiz_outlined),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            sentences.isEmpty
                                ? s.profileStartQuiz
                                : s.profileMore(open),
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                      ],
                    ),
                    TextButton(
                      key: const ValueKey('profile-quiz'),
                      onPressed: openQuiz,
                      child: Text(s.profileAnswerNow),
                    ),
                  ],
                ),
              ),
            ),
          ],
          DemoNote(text: s.profileDemoNote),
        ],
      ),
    );
  }
}

/// Asks for one sentence. Pops with the trimmed text, or with nothing.
class _SentenceDialog extends StatefulWidget {
  const _SentenceDialog({required this.initial});

  final String initial;

  @override
  State<_SentenceDialog> createState() => _SentenceDialogState();
}

class _SentenceDialogState extends State<_SentenceDialog> {
  late final _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return AlertDialog(
      content: TextField(
        key: const ValueKey('sentence-field'),
        controller: _text,
        autofocus: true,
        maxLines: 3,
        minLines: 1,
        maxLength: 160,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(hintText: s.profileNoteHint),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.cancel),
        ),
        FilledButton(
          key: const ValueKey('sentence-save'),
          onPressed: () => Navigator.of(context).pop(_text.text.trim()),
          child: Text(s.save),
        ),
      ],
    );
  }
}
