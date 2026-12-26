import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide StorageException;

import 'app/app.dart';
import 'app/app_config.dart';
import 'app/app_services.dart';
import 'data/account/backend_account_service.dart';
import 'data/clocks.dart';
import 'data/demo/demo_pick_service.dart';
import 'data/demo/demo_place_source.dart';
import 'data/demo/seasonal_weather_source.dart';
import 'data/memory/in_memory_analytics.dart';
import 'data/memory/in_memory_repositories.dart';
import 'data/platform/url_launcher_link_opener.dart';
import 'data/supabase/native_identity_tokens.dart';
import 'data/supabase/supabase_auth_gateway.dart';
import 'data/supabase/supabase_profile_repository.dart';
import 'domain/account.dart';
import 'domain/services.dart';

/// Composition root: the only place that decides which implementations run.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final services = await buildServices(await loadConfig());
  runApp(OutingPickerApp(services: services));
}

/// The bundled `.env` (see .env.example). An empty one means no backend.
Future<AppConfig> loadConfig() async {
  try {
    return AppConfig.parse(await rootBundle.loadString('.env'));
  } on FlutterError {
    return AppConfig.none;
  }
}

/// With a backend in [config] the profile is saved in Supabase and people
/// can sign in. Everything else is still demo or in-memory, as is the whole
/// app without a backend.
Future<AppServices> buildServices(AppConfig config) async {
  // A clock the demo can push forward to show the day-after check-in.
  // Swap for SystemClock() together with the demo data.
  final clock = DemoClock();

  ProfileRepository profiles = InMemoryProfileRepository();
  AccountService? accounts;
  if (config.hasBackend) {
    await Supabase.initialize(
      url: config.supabaseUrl!,
      publishableKey: config.supabasePublishableKey!,
    );
    final client = Supabase.instance.client;
    final account = BackendAccountService(
      auth: SupabaseAuthGateway(client),
      tokens: NativeIdentityTokens(
        newRawNonce: client.auth.generateRawNonce,
        googleWebClientId: config.googleWebClientId,
        googleIosClientId: config.googleIosClientId,
      ),
    );
    accounts = account;
    profiles = SupabaseProfileRepository(
      client,
      ensureSession: account.ensureSession,
    );
  }

  return AppServices(
    profiles: profiles,
    outings: InMemoryOutingRepository(), // a later stage: backend storage
    picks: DemoPickService(), // Stage 3 and 4: the server pick engine
    places: const DemoPlaceSource(),
    weather: const SeasonalWeatherSource(),
    analytics: InMemoryAnalytics(clock),
    links: const UrlLauncherLinkOpener(),
    accounts: accounts,
    clock: clock,
    isDemo: true,
  );
}
