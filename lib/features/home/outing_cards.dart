import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../domain/outing.dart';
import '../../domain/services.dart';
import '../../l10n/l10n.dart';
import '../checkin/checkin_screen.dart';
import '../plan/plan_screen.dart';

/// Shown on Home when the day-after check-in of an outing is waiting.
class CheckinDueCard extends StatelessWidget {
  const CheckinDueCard({super.key, required this.outing});

  final Outing outing;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      color: scheme.primaryContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.checkinDueTitle(outing.pick.title),
              style: theme.textTheme.titleLarge?.copyWith(
                color: scheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              key: const ValueKey('open-checkin'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => CheckinScreen(outing: outing),
                ),
              ),
              child: Text(s.checkinDueAction),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown on Home while a chosen outing is still ahead.
class UpcomingCard extends StatelessWidget {
  const UpcomingCard({super.key, required this.outing});

  final Outing outing;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    final dates = MaterialLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${s.upcomingTitle} · ${dates.formatMediumDate(outing.request.day)}',
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(outing.pick.title, style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Wrap(
              spacing: 4,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => PlanScreen(outing: outing),
                    ),
                  ),
                  child: Text(s.upcomingAction),
                ),
                DemoDayJump(outing: outing),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Demo only: moves the clock to the morning after [outing], so the
/// check-in can be seen without waiting. Shows nothing with a real clock.
class DemoDayJump extends StatelessWidget {
  const DemoDayJump({super.key, required this.outing});

  final Outing outing;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.read(context);
    final clock = app.services.clock;
    if (clock is! AdjustableClock) return const SizedBox.shrink();
    return TextButton.icon(
      key: const ValueKey('demo-day-jump'),
      icon: const Icon(Icons.fast_forward_outlined, size: 18),
      label: Text(context.s.demoSkipDay),
      onPressed: () {
        final morningAfter = outing.checkinFrom.add(const Duration(hours: 9));
        final wait = morningAfter.difference(clock.now());
        if (wait > Duration.zero) clock.advance(wait);
        app.clockMoved();
        Navigator.of(context).popUntil((route) => route.isFirst);
      },
    );
  }
}
