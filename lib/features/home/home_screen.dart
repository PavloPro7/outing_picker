import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../domain/dates.dart';
import '../../domain/outing.dart';
import '../../domain/profile.dart';
import '../../l10n/l10n.dart';
import '../common/widgets.dart';
import '../picks/picks_screen.dart';
import '../profile/profile_screen.dart';
import '../settings/settings_screen.dart';
import 'outing_cards.dart';

enum _DayMode { today, weekend, custom }

/// The hub of the app: the request form, plus the plan or check-in that is
/// waiting for the user.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _budgets = [50, 100, 200];

  final _city = TextEditingController();
  final _budgetField = TextEditingController();
  final _scroll = ScrollController();

  /// The check-in or plan card shown at the top, to notice a new one.
  String? _topCard;
  List<String> _cities = const [];
  _DayMode _dayMode = _DayMode.weekend;
  DateTime? _customDay;
  int _budget = 100;
  bool _otherBudget = false;
  Party _party = Party.partner;
  int _people = 2;
  int _stops = 2;

  @override
  void initState() {
    super.initState();
    final app = AppScope.read(context);
    final last = app.lastRequest;
    if (last != null) {
      _city.text = last.city;
      _party = last.party;
      _people = last.people;
      _stops = last.stops;
      _otherBudget = !_budgets.contains(last.budgetEur);
      _budget = last.budgetEur;
      if (_otherBudget) _budgetField.text = '${last.budgetEur}';
    } else {
      // The demo engine only has places for Köln, so start there.
      if (app.services.isDemo) _city.text = 'Köln';
      final (party, people) = switch (app.profile.value(SignalKeys.company)) {
        'alone' => (Party.alone, 1),
        'friends' => (Party.friends, 3),
        'family' => (Party.family, 4),
        _ => (Party.partner, 2),
      };
      _party = party;
      _people = people;
    }
    _suggestCities(_city.text);
  }

  @override
  void dispose() {
    _city.dispose();
    _budgetField.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _suggestCities(String typed) async {
    final found = await AppScope.read(context).services.places.cities(typed);
    // Drop the answer when the user has typed on in the meantime.
    if (mounted && typed == _city.text) setState(() => _cities = found);
  }

  /// The date the user picked, unless that day is over by now.
  DateTime? _pickedDay(DateTime today) {
    final picked = _customDay;
    return picked == null || picked.isBefore(today) ? null : picked;
  }

  DateTime _day(DateTime now) => switch (_dayMode) {
    _DayMode.today => dateOnly(now),
    _DayMode.weekend => weekendDay(now),
    _DayMode.custom => _pickedDay(dateOnly(now)) ?? dateOnly(now),
  };

  Future<void> _pickDay() async {
    final today = dateOnly(AppScope.read(context).now);
    final picked = await showDatePicker(
      context: context,
      initialDate: _pickedDay(today) ?? today,
      firstDate: today,
      lastDate: DateTime(today.year, today.month, today.day + 180),
    );
    if (picked != null && mounted) {
      setState(() {
        _customDay = picked;
        _dayMode = _DayMode.custom;
      });
    }
  }

  void _setParty(Party party) => setState(() {
    _party = party;
    _people = switch (party) {
      Party.alone => 1,
      Party.partner => 2,
      Party.friends => 3,
      Party.family => 4,
    };
  });

  void _submit() {
    final s = context.s;
    final app = AppScope.read(context);
    final city = _city.text.trim();
    if (city.isEmpty) {
      showMessage(context, s.requestCityMissing);
      return;
    }
    final budget = _otherBudget
        ? int.tryParse(_budgetField.text.trim()) ?? 0
        : _budget;
    if (budget <= 0) {
      showMessage(context, s.requestBudgetMissing);
      return;
    }
    final request = OutingRequest(
      city: city,
      day: _day(app.now),
      budgetEur: budget,
      party: _party,
      people: _people,
      stops: _stops,
    );
    app.rememberRequest(request);
    FocusScope.of(context).unfocus();
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => PicksScreen(request: request)),
    );
  }

  void _open(Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    final app = AppScope.watch(context);
    final dates = MaterialLocalizations.of(context);
    final day = _day(app.now);
    final groupParty = _party == Party.friends || _party == Party.family;
    final due = app.dueCheckin;
    final upcoming = app.upcoming;

    // A new card at the top must be seen: the form may be scrolled down
    // from the last request.
    final topCard = due != null
        ? 'checkin-${due.id}'
        : upcoming != null
        ? 'plan-${upcoming.id}-${upcoming.pick.id}'
        : null;
    if (topCard != _topCard) {
      _topCard = topCard;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.jumpTo(0);
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(s.appName),
        actions: [
          IconButton(
            key: const ValueKey('open-profile'),
            tooltip: s.openProfile,
            icon: const Icon(Icons.person_outline),
            onPressed: () => _open(const ProfileScreen()),
          ),
          IconButton(
            key: const ValueKey('open-settings'),
            tooltip: s.openSettings,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => _open(const SettingsScreen()),
          ),
        ],
      ),
      body: PageList(
        controller: _scroll,
        children: [
          if (due != null) CheckinDueCard(outing: due),
          if (due == null && upcoming != null) UpcomingCard(outing: upcoming),
          if (due != null || upcoming != null) const SizedBox(height: 20),
          Text(s.requestHeadline, style: theme.textTheme.headlineMedium),

          SectionLabel(s.requestCity),
          TextField(
            key: const ValueKey('city-field'),
            controller: _city,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              hintText: s.requestCityHint,
              prefixIcon: const Icon(Icons.location_city_outlined),
            ),
            onChanged: _suggestCities,
          ),
          if (_cities.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final city in _cities.take(4))
                  if (city != _city.text)
                    ActionChip(
                      label: Text(city),
                      onPressed: () {
                        _city.text = city;
                        _suggestCities(city);
                      },
                    ),
              ],
            ),
          ],
          if (app.services.isDemo) DemoNote(text: s.requestCityDemoHint),

          SectionLabel(s.requestDay),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              ChoiceChip(
                key: const ValueKey('day-today'),
                label: Text(s.dayToday),
                selected: _dayMode == _DayMode.today,
                onSelected: (_) => setState(() => _dayMode = _DayMode.today),
              ),
              ChoiceChip(
                key: const ValueKey('day-weekend'),
                label: Text(s.dayWeekend),
                selected: _dayMode == _DayMode.weekend,
                onSelected: (_) => setState(() => _dayMode = _DayMode.weekend),
              ),
              ChoiceChip(
                key: const ValueKey('day-pick'),
                label: Text(s.dayPick),
                selected: _dayMode == _DayMode.custom,
                onSelected: (_) => _pickDay(),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(dates.formatFullDate(day), style: theme.textTheme.bodyMedium),

          SectionLabel(s.requestBudget),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final amount in _budgets)
                ChoiceChip(
                  label: Text(s.money(amount)),
                  selected: !_otherBudget && _budget == amount,
                  onSelected: (_) => setState(() {
                    _otherBudget = false;
                    _budget = amount;
                  }),
                ),
              ChoiceChip(
                label: Text(s.requestBudgetOther),
                selected: _otherBudget,
                onSelected: (_) => setState(() => _otherBudget = true),
              ),
            ],
          ),
          if (_otherBudget) ...[
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey('budget-field'),
              controller: _budgetField,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(5),
              ],
              decoration: InputDecoration(
                hintText: s.requestBudgetField,
                prefixIcon: const Icon(Icons.euro_outlined),
              ),
            ),
          ],

          SectionLabel(s.requestWho),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final party in Party.values)
                ChoiceChip(
                  label: Text(s.party(party)),
                  selected: _party == party,
                  onSelected: (_) => _setParty(party),
                ),
            ],
          ),
          if (groupParty)
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: _people > 2
                      ? () => setState(() => _people--)
                      : null,
                ),
                Flexible(
                  child: Text(
                    s.people(_people),
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: _people < 8
                      ? () => setState(() => _people++)
                      : null,
                ),
              ],
            ),

          SectionLabel(s.requestStops),
          Wrap(
            spacing: 8,
            children: [
              for (final count in const [1, 2, 3])
                ChoiceChip(
                  label: Text('$count'),
                  selected: _stops == count,
                  onSelected: (_) => setState(() => _stops = count),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(s.stopsHint(_stops), style: theme.textTheme.bodyMedium),
        ],
      ),
      bottomNavigationBar: BottomBar(
        children: [
          FilledButton(
            key: const ValueKey('submit-request'),
            onPressed: _submit,
            child: Text(s.requestSubmit),
          ),
        ],
      ),
    );
  }
}
