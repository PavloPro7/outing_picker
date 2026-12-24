import 'package:flutter/foundation.dart';

import '../../domain/services.dart';

class LoggedEvent {
  const LoggedEvent(this.name, this.props, this.at);

  final String name;
  final Map<String, Object?> props;
  final DateTime at;
}

/// Keeps funnel events in memory so they can be read in Settings. Nothing
/// leaves the device. A later stage sends the same events to the backend.
class InMemoryAnalytics extends ChangeNotifier implements Analytics, EventLog {
  InMemoryAnalytics(this._clock);

  final Clock _clock;
  final List<LoggedEvent> _events = [];

  /// Newest last.
  List<LoggedEvent> get events => List.unmodifiable(_events);

  int count(String event) => _events.where((e) => e.name == event).length;

  @override
  List<String> get lines => [
    for (final e in _events) e.props.isEmpty ? e.name : '${e.name} ${e.props}',
  ];

  @override
  void log(String event, [Map<String, Object?> props = const {}]) {
    _events.add(LoggedEvent(event, Map.unmodifiable(props), _clock.now()));
    if (_events.length > 300) _events.removeAt(0);
    notifyListeners();
  }

  void clear() {
    _events.clear();
    notifyListeners();
  }
}
