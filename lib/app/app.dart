import 'package:material_ui/material_ui.dart';

import '../features/home/home_screen.dart';
import '../features/common/widgets.dart';
import '../features/welcome/welcome_screen.dart';
import '../l10n/l10n.dart';
import 'app_scope.dart';
import 'app_services.dart';
import 'app_state.dart';
import 'theme.dart';

class OutingPickerApp extends StatefulWidget {
  const OutingPickerApp({super.key, required this.services});

  final AppServices services;

  @override
  State<OutingPickerApp> createState() => _OutingPickerAppState();
}

class _OutingPickerAppState extends State<OutingPickerApp> {
  late final AppState _app = AppState(widget.services);

  @override
  void initState() {
    super.initState();
    _app.load();
  }

  @override
  void dispose() {
    _app.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      app: _app,
      child: ValueListenableBuilder<Locale?>(
        valueListenable: _app.localeChoice,
        builder: (context, locale, _) => MaterialApp(
          onGenerateTitle: (context) => context.s.appName,
          debugShowCheckedModeBanner: false,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          locale: locale,
          supportedLocales: const [Locale('en'), Locale('de')],
          localizationsDelegates: [
            const AppStringsDelegate(),
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: const RootScreen(),
        ),
      ),
    );
  }
}

/// The bottom of the navigation stack: Welcome for a new user, Home for
/// everyone else. Screens return here with `popUntil((r) => r.isFirst)`.
class RootScreen extends StatelessWidget {
  const RootScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.watch(context);
    final s = context.s;
    return switch (app.phase) {
      LoadPhase.loading => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      LoadPhase.failed => Scaffold(
        body: StateMessage(
          icon: Icons.cloud_off_outlined,
          title: s.loadFailedTitle,
          actionLabel: s.retry,
          onAction: app.load,
        ),
      ),
      LoadPhase.ready =>
        app.profile.isEmpty ? const WelcomeScreen() : const HomeScreen(),
    };
  }
}
