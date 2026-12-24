import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../common/widgets.dart';
import '../quiz/quiz_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: PageList(
          children: [
            const SizedBox(height: 28),
            Text(
              s.appName,
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.primary,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(height: 12),
            Text(s.welcomeTitle, style: theme.textTheme.displaySmall),
            const SizedBox(height: 16),
            Text(s.welcomeBody, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 28),
            _Step(icon: Icons.quiz_outlined, text: s.welcomeStepQuiz),
            _Step(icon: Icons.auto_awesome_outlined, text: s.welcomeStepPicks),
            _Step(icon: Icons.casino_outlined, text: s.welcomeStepWheel),
            const DemoNote(),
          ],
        ),
      ),
      bottomNavigationBar: BottomBar(
        children: [
          FilledButton(
            key: const ValueKey('welcome-start'),
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => const QuizScreen())),
            child: Text(s.welcomeStart),
          ),
        ],
      ),
    );
  }
}

/// One line of "what happens next".
class _Step extends StatelessWidget {
  const _Step({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: scheme.primaryContainer,
            foregroundColor: scheme.onPrimaryContainer,
            child: Icon(icon, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(child: Text(text, style: theme.textTheme.titleMedium)),
        ],
      ),
    );
  }
}
