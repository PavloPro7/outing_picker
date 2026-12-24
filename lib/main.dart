import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/app_services.dart';
import 'data/clocks.dart';
import 'data/demo/demo_pick_service.dart';
import 'data/demo/demo_place_source.dart';
import 'data/demo/seasonal_weather_source.dart';
import 'data/memory/in_memory_analytics.dart';
import 'data/memory/in_memory_repositories.dart';
import 'data/platform/url_launcher_link_opener.dart';

/// Composition root: the only place that decides which implementations run.
/// Everything below is demo or in-memory except the link opener.
void main() {
  // A clock the demo can push forward to show the day-after check-in.
  // Swap for SystemClock() together with the demo data.
  final clock = DemoClock();
  final services = AppServices(
    profiles: InMemoryProfileRepository(), // Stage 2: backend storage
    outings: InMemoryOutingRepository(), // Stage 2: backend storage
    picks: DemoPickService(), // Stage 3 and 4: the server pick engine
    places: const DemoPlaceSource(),
    weather: const SeasonalWeatherSource(),
    analytics: InMemoryAnalytics(clock),
    links: const UrlLauncherLinkOpener(),
    clock: clock,
    isDemo: true,
  );
  runApp(OutingPickerApp(services: services));
}
