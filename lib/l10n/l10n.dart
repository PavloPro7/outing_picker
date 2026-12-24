import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'app_strings.dart';

export 'app_strings.dart';

/// Hands the right [AppStrings] to the widget tree for the active locale.
class AppStringsDelegate extends LocalizationsDelegate<AppStrings> {
  const AppStringsDelegate();

  @override
  bool isSupported(Locale locale) =>
      supportedLanguageCodes.contains(locale.languageCode);

  @override
  Future<AppStrings> load(Locale locale) =>
      SynchronousFuture(stringsFor(locale.languageCode));

  @override
  bool shouldReload(AppStringsDelegate old) => false;
}

extension AppStringsContext on BuildContext {
  /// The texts for the active language.
  AppStrings get s => Localizations.of<AppStrings>(this, AppStrings)!;
}
