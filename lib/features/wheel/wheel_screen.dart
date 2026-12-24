import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../domain/outing.dart';
import '../../domain/services.dart';
import '../../l10n/l10n.dart';
import '../common/widgets.dart';
import 'pick_wheel.dart';

/// Lets the wheel choose between the picks the user did not turn down.
/// Pops with the pick the user accepts, or with nothing.
class WheelScreen extends StatefulWidget {
  const WheelScreen({super.key, required this.picks, this.random});

  /// At least two picks.
  final List<Pick> picks;
  final Random? random;

  @override
  State<WheelScreen> createState() => _WheelScreenState();
}

class _WheelScreenState extends State<WheelScreen> {
  final _wheel = GlobalKey<PickWheelState>();
  Pick? _landed;
  bool _spinning = false;
  int _spins = 0;

  void _spin() {
    setState(() {
      _spinning = true;
      _landed = null;
    });
    _wheel.currentState?.spin();
  }

  void _onLanded(int index) {
    final pick = widget.picks[index];
    _spins++;
    AppScope.read(context).services.analytics.log(Events.wheelSpun, {
      'pick': pick.id,
      'badge': pick.badge.name,
      'spin': _spins,
    });
    setState(() {
      _spinning = false;
      _landed = pick;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    final landed = _landed;

    return Scaffold(
      appBar: AppBar(title: Text(s.wheelTitle)),
      body: PageList(
        children: [
          Text(s.wheelFair, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: PickWheel(
              key: _wheel,
              labels: [for (final pick in widget.picks) pick.title],
              random: widget.random,
              onLanded: _onLanded,
            ),
          ),
          const SizedBox(height: 16),
          if (landed != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      s.wheelResult(landed.title),
                      key: const ValueKey('wheel-result'),
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 14),
                    FilledButton(
                      key: const ValueKey('wheel-choose'),
                      onPressed: () => Navigator.of(context).pop(landed),
                      child: Text(s.choose),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      key: const ValueKey('wheel-again'),
                      onPressed: _spin,
                      child: Text(s.wheelAgain),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: landed == null
          ? BottomBar(
              children: [
                FilledButton.icon(
                  key: const ValueKey('wheel-spin'),
                  icon: const Icon(Icons.casino_outlined),
                  label: Text(s.wheelSpin),
                  onPressed: _spinning ? null : _spin,
                ),
              ],
            )
          : null,
    );
  }
}
