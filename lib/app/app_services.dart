import '../domain/services.dart';

/// Everything the app talks to, assembled once in main.dart.
class AppServices {
  const AppServices({
    required this.profiles,
    required this.outings,
    required this.picks,
    required this.places,
    required this.weather,
    required this.analytics,
    required this.links,
    required this.clock,
    this.isDemo = false,
    this.stepPause = const Duration(milliseconds: 500),
  });

  final ProfileRepository profiles;
  final OutingRepository outings;
  final PickService picks;
  final PlaceSource places;
  final WeatherSource weather;
  final Analytics analytics;
  final LinkOpener links;
  final Clock clock;

  /// True while the demo engine and demo data are used. The UI then says so.
  final bool isDemo;

  /// How long the quick steps of the loading screen stay visible. Tests
  /// set it to zero.
  final Duration stepPause;
}
