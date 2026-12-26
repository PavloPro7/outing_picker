/// What this build is connected to, read once at startup from the bundled
/// `.env` file. Everything in it is public client configuration that ships
/// inside the app, so a secret key must never be put there.
class AppConfig {
  const AppConfig({
    this.supabaseUrl,
    this.supabasePublishableKey,
    this.googleWebClientId,
    this.googleIosClientId,
  });

  /// Reads `KEY=value` lines. Blank lines and lines starting with `#` are
  /// skipped. A missing or empty value counts as not set.
  factory AppConfig.parse(String text) {
    final values = <String, String>{};
    for (final raw in text.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      final split = line.indexOf('=');
      if (split <= 0) continue;
      var value = line.substring(split + 1).trim();
      final quoted =
          value.length >= 2 &&
          ((value.startsWith('"') && value.endsWith('"')) ||
              (value.startsWith("'") && value.endsWith("'")));
      if (quoted) value = value.substring(1, value.length - 1).trim();
      if (value.isNotEmpty) values[line.substring(0, split).trim()] = value;
    }
    return AppConfig(
      supabaseUrl: values['SUPABASE_URL'],
      supabasePublishableKey: values['SUPABASE_PUBLISHABLE_KEY'],
      googleWebClientId: values['GOOGLE_WEB_CLIENT_ID'],
      googleIosClientId: values['GOOGLE_IOS_CLIENT_ID'],
    );
  }

  /// No backend: the profile lives in memory, as in the first demo.
  static const none = AppConfig();

  final String? supabaseUrl;
  final String? supabasePublishableKey;

  /// The Google OAuth client of type "Web application". Google sign-in
  /// needs it on both platforms.
  final String? googleWebClientId;

  /// The Google OAuth client of type "iOS". Only the iPhone app needs it.
  final String? googleIosClientId;

  /// True when the profile is saved on the server.
  bool get hasBackend => supabaseUrl != null && supabasePublishableKey != null;
}
