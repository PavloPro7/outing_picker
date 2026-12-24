import 'package:material_ui/material_ui.dart';

import '../../domain/outing.dart';
import '../../l10n/l10n.dart';

IconData stopIcon(StopKind kind) => switch (kind) {
  StopKind.activity => Icons.local_activity_outlined,
  StopKind.food => Icons.restaurant_outlined,
  StopKind.between => Icons.directions_walk_outlined,
};

/// One pick: what it is, why it fits, what it costs, where the data is from.
class PickCard extends StatelessWidget {
  const PickCard({
    super.key,
    required this.pick,
    required this.request,
    required this.onChoose,
    required this.onReject,
  });

  final Pick pick;
  final OutingRequest request;
  final VoidCallback onChoose;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final budget = BudgetCheck.of(pick, request);
    final surprise = pick.badge == PickBadge.surprise;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (pick.badge != PickBadge.none)
            Container(
              color: surprise
                  ? scheme.tertiaryContainer
                  : scheme.secondaryContainer,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    surprise ? Icons.auto_awesome : Icons.verified_outlined,
                    size: 18,
                    color: surprise
                        ? scheme.onTertiaryContainer
                        : scheme.onSecondaryContainer,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      surprise ? s.badgeSurprise : s.badgeSafe,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: surprise
                            ? scheme.onTertiaryContainer
                            : scheme.onSecondaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(pick.title, style: theme.textTheme.headlineSmall),
                const SizedBox(height: 10),
                for (final stop in pick.stops)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          stopIcon(stop.kind),
                          size: 18,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            stop.name,
                            style: theme.textTheme.bodyLarge,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.whyTitle,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(pick.reason, style: theme.textTheme.bodyMedium),
                    ],
                  ),
                ),
                if (pick.caution != null) ...[
                  const SizedBox(height: 10),
                  _IconLine(icon: Icons.info_outline, text: pick.caution!),
                ],
                const SizedBox(height: 10),
                _IconLine(
                  icon: Icons.payments_outlined,
                  text: s.priceForParty(
                    pick.minEur,
                    pick.maxEur,
                    request.people,
                  ),
                  strong: true,
                ),
                const SizedBox(height: 4),
                _IconLine(
                  icon: budget.fits
                      ? Icons.check_circle_outline
                      : Icons.warning_amber_outlined,
                  text: budget.fits ? s.fitsBudget : s.overBudget,
                ),
                const SizedBox(height: 4),
                _IconLine(
                  icon: Icons.roofing_outlined,
                  text: s.setting(pick.setting),
                ),
                if (pick.credits.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    '${s.sourceLabel}: '
                    '${pick.credits.map((c) => c.label).join(', ')}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                FilledButton(
                  key: ValueKey('choose-${pick.id}'),
                  onPressed: onChoose,
                  child: Text(s.choose),
                ),
                Center(
                  child: TextButton(
                    key: ValueKey('reject-${pick.id}'),
                    onPressed: onReject,
                    child: Text(s.notForMe),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IconLine extends StatelessWidget {
  const _IconLine({
    required this.icon,
    required this.text,
    this.strong = false,
  });

  final IconData icon;
  final String text;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: strong
                ? theme.textTheme.titleMedium
                : theme.textTheme.bodyMedium,
          ),
        ),
      ],
    );
  }
}
