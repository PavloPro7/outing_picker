import 'package:flutter_test/flutter_test.dart';
import 'package:outing_picker/app/app.dart';
import 'package:outing_picker/app/app_config.dart';
import 'package:outing_picker/features/welcome/welcome_screen.dart';
import 'package:outing_picker/main.dart' as app;

void main() {
  // The .env of a real build names a backend. A test must not connect to
  // it, so the composition root is started with "no backend" here.
  testWidgets('the composition root without a backend starts the app on '
      'Welcome', (tester) async {
    final services = await app.buildServices(AppConfig.none);
    await tester.pumpWidget(OutingPickerApp(services: services));
    await tester.pumpAndSettle();

    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(services.accounts, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the bundled .env can be read, whatever it holds', (
    tester,
  ) async {
    expect(await app.loadConfig(), isA<AppConfig>());
  });
}
