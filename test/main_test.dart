import 'package:flutter_test/flutter_test.dart';
import 'package:outing_picker/features/welcome/welcome_screen.dart';
import 'package:outing_picker/main.dart' as app;

void main() {
  testWidgets('the real composition root starts the app on Welcome', (
    tester,
  ) async {
    app.main();
    await tester.pumpAndSettle();

    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
