import 'package:material_ui/material_ui.dart';

import 'app_state.dart';

/// Gives every screen the shared [AppState].
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState app, required super.child})
    : super(notifier: app);

  /// The shared state. The calling widget rebuilds when it changes.
  static AppState watch(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// The shared state without rebuilding. For callbacks and initState.
  static AppState read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
