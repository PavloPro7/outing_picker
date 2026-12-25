import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:outing_picker/app/theme.dart';

/// The WCAG contrast ratio of two colours, from 1 to 21.
double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  test('the dark theme shows the brand colour as it is', () {
    expect(buildTheme(Brightness.dark).colorScheme.primary, brandColor);
  });

  for (final brightness in Brightness.values) {
    test('the main colour is readable in the ${brightness.name} theme', () {
      final scheme = buildTheme(brightness).colorScheme;
      // Button text on the main colour.
      expect(
        _contrast(scheme.onPrimary, scheme.primary),
        greaterThanOrEqualTo(4.5),
      );
      // The main colour as text and icons on the page and on a card.
      expect(
        _contrast(scheme.primary, scheme.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(scheme.primary, scheme.surfaceContainerLow),
        greaterThanOrEqualTo(4.5),
      );
    });
  }
}
