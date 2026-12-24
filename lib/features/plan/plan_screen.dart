import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../domain/links.dart';
import '../../domain/outing.dart';
import '../../domain/services.dart';
import '../../l10n/l10n.dart';
import '../common/widgets.dart';
import '../home/outing_cards.dart';
import '../picks/pick_card.dart';

/// The chosen pick as a plan: stops in order, the budget, and the links
/// that turn it into a real day out.
class PlanScreen extends StatefulWidget {
  const PlanScreen({super.key, required this.outing});

  final Outing outing;

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  late final Future<WeatherOutlook?> _weather = _loadWeather();

  Outing get _outing => widget.outing;
  Pick get _pick => widget.outing.pick;
  OutingRequest get _request => widget.outing.request;

  Future<WeatherOutlook?> _loadWeather() async {
    try {
      return await AppScope.read(context).services.weather
          .outlook(_request.city, _request.day);
    } on WeatherUnavailableException {
      return null; // The plan simply shows no weather line.
    }
  }

  Future<void> _open(Uri link, String kind) async {
    final services = AppScope.read(context).services;
    // Demo links are typed in by hand, so their taps may be counted.
    // Stage 3: source links handed out by a place-data provider must be
    // opened without logging when the provider forbids click tracking.
    services.analytics.log(Events.linkOpened, {'kind': kind});
    final opened = await services.links.open(link);
    if (!opened && mounted) showMessage(context, context.s.linkFailed);
  }

  Future<void> _copyPlan() async {
    final s = context.s;
    final dates = MaterialLocalizations.of(context);
    final text = s.planText(
      day: dates.formatFullDate(_request.day),
      title: _pick.title,
      stops: [
        for (final stop in _pick.stops)
          stop.startMinutes == null
              ? stop.name
              : '${s.clock(stop.startMinutes!)} ${stop.name}',
      ],
      minEur: _pick.minEur,
      maxEur: _pick.maxEur,
      people: _request.people,
    );
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) showMessage(context, s.planShared);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dates = MaterialLocalizations.of(context);
    final budget = BudgetCheck.of(_pick, _request);
    final toOpen = _pick.nextToOpen;
    final outdoors = _pick.stops.any((s) => s.setting == Setting.outdoor);

    return Scaffold(
      appBar: AppBar(title: Text(s.planTitle)),
      body: PageList(
        children: [
          Text(
            dates.formatFullDate(_request.day),
            style: theme.textTheme.labelLarge?.copyWith(color: scheme.primary),
          ),
          const SizedBox(height: 4),
          Text(_pick.title, style: theme.textTheme.headlineMedium),
          if (_outing.chosenBy == ChosenBy.wheel) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.casino_outlined, size: 18, color: scheme.primary),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(s.planByWheel, style: theme.textTheme.labelLarge),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Text(_pick.reason, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 18),
          for (final stop in _pick.stops)
            _StopTile(
              stop: stop,
              people: _request.people,
              onWebsite: stop.link == null
                  ? null
                  : () => _open(stop.link!, 'website'),
              // Our own search link, not a link handed out by a data
              // provider, so its taps may be counted.
              onMaps: () =>
                  _open(mapsSearchLink(stop.name, _request.city), 'maps'),
            ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.planBudget, style: theme.textTheme.labelLarge),
                  const SizedBox(height: 4),
                  Text(
                    s.planBudgetLine(
                      _pick.minEur,
                      _pick.maxEur,
                      _request.budgetEur,
                    ),
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: budget.share,
                      minHeight: 10,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${budget.fits ? s.fitsBudget : s.overBudget}. '
                    '${s.estimateNote}',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
          FutureBuilder<WeatherOutlook?>(
            future: _weather,
            builder: (context, snapshot) {
              final outlook = snapshot.data;
              if (outlook == null) return const SizedBox.shrink();
              final dressWarm = outdoors && outlook.kind == WeatherKind.cold;
              return Padding(
                padding: const EdgeInsets.only(top: 14),
                child: _Note(
                  icon: Icons.thermostat_outlined,
                  text:
                      '${s.weatherTypical(outlook)}'
                      '${dressWarm ? ' ${s.weatherDressWarm}' : ''}',
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          _Note(icon: Icons.schedule_outlined, text: s.planCheckHours),
          const SizedBox(height: 18),
          if (toOpen != null) ...[
            FilledButton.icon(
              key: const ValueKey('plan-open-site'),
              icon: const Icon(Icons.open_in_new),
              label: Text(s.planOpenSite(toOpen.name)),
              onPressed: () => _open(toOpen.link!, 'website'),
            ),
            const SizedBox(height: 8),
          ],
          OutlinedButton.icon(
            key: const ValueKey('plan-share'),
            icon: const Icon(Icons.copy_outlined),
            label: Text(s.planShare),
            onPressed: _copyPlan,
          ),
          const SizedBox(height: 16),
          if (_outing.report == null) ...[
            _Note(icon: Icons.chat_bubble_outline, text: s.planAfter),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: DemoDayJump(outing: _outing),
            ),
          ],
          if (_pick.credits.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '${s.sourceLabel}: '
                '${_pick.credits.map((c) => c.label).join(', ')}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: BottomBar(
        children: [
          FilledButton.tonal(
            key: const ValueKey('plan-done'),
            onPressed: () =>
                Navigator.of(context).popUntil((route) => route.isFirst),
            child: Text(s.planDone),
          ),
        ],
      ),
    );
  }
}

class _StopTile extends StatelessWidget {
  const _StopTile({
    required this.stop,
    required this.people,
    required this.onWebsite,
    required this.onMaps,
  });

  final PickStop stop;
  final int people;
  final VoidCallback? onWebsite;
  final VoidCallback onMaps;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final start = stop.startMinutes;
    final where = [stop.area, stop.address].nonNulls.join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: scheme.primaryContainer,
                foregroundColor: scheme.onPrimaryContainer,
                child: Icon(stopIcon(stop.kind), size: 20),
              ),
              if (start != null) ...[
                const SizedBox(height: 4),
                Text(s.clock(start), style: theme.textTheme.labelMedium),
              ],
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.stopKind(stop.kind),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                Text(stop.name, style: theme.textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(stop.description, style: theme.textTheme.bodyMedium),
                if (where.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    where,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  [
                    s.priceForParty(stop.minEur, stop.maxEur, people),
                    if (stop.bookAhead) s.bookAhead,
                  ].join(' · '),
                  style: theme.textTheme.labelLarge,
                ),
                Wrap(
                  spacing: 4,
                  children: [
                    if (onWebsite != null)
                      TextButton.icon(
                        icon: const Icon(Icons.open_in_new, size: 18),
                        label: Text(s.planWebsite),
                        onPressed: onWebsite,
                      ),
                    TextButton.icon(
                      icon: const Icon(Icons.map_outlined, size: 18),
                      label: Text(s.planMaps),
                      onPressed: onMaps,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
      ],
    );
  }
}
