import 'package:flutter_test/flutter_test.dart';
import 'package:outing_picker/app/app_config.dart';

void main() {
  test('an empty file means no backend and no Google sign-in', () {
    final config = AppConfig.parse('');

    expect(config.hasBackend, isFalse);
    expect(config.googleWebClientId, isNull);
    expect(config.googleIosClientId, isNull);
  });

  test('the example file runs the app without a backend', () {
    // The same shape as .env.example: comments, blank lines, empty values.
    final config = AppConfig.parse('''
# Public client-side values only.
SUPABASE_URL=
# Example: SUPABASE_PUBLISHABLE_KEY=sb_publishable_your_key_here
SUPABASE_PUBLISHABLE_KEY=

GOOGLE_WEB_CLIENT_ID=
GOOGLE_IOS_CLIENT_ID=
''');

    expect(config.hasBackend, isFalse);
    expect(config.supabaseUrl, isNull);
  });

  test('reads the four values', () {
    final config = AppConfig.parse(
      'SUPABASE_URL=https://abc.supabase.co\n'
      'SUPABASE_PUBLISHABLE_KEY=sb_publishable_123\n'
      'GOOGLE_WEB_CLIENT_ID=web.apps.googleusercontent.com\n'
      'GOOGLE_IOS_CLIENT_ID=ios.apps.googleusercontent.com\n',
    );

    expect(config.hasBackend, isTrue);
    expect(config.supabaseUrl, 'https://abc.supabase.co');
    expect(config.supabasePublishableKey, 'sb_publishable_123');
    expect(config.googleWebClientId, 'web.apps.googleusercontent.com');
    expect(config.googleIosClientId, 'ios.apps.googleusercontent.com');
  });

  test('copes with Windows line ends, spaces, quotes and "=" in a value', () {
    final config = AppConfig.parse(
      '  SUPABASE_URL = "https://abc.supabase.co" \r\n'
      "SUPABASE_PUBLISHABLE_KEY='sb_publishable_a=b'\r\n"
      'not a setting\r\n'
      '=no name\r\n',
    );

    expect(config.supabaseUrl, 'https://abc.supabase.co');
    expect(config.supabasePublishableKey, 'sb_publishable_a=b');
    expect(config.hasBackend, isTrue);
  });

  test('half a backend is no backend', () {
    expect(
      AppConfig.parse('SUPABASE_URL=https://abc.supabase.co').hasBackend,
      isFalse,
    );
    expect(
      AppConfig.parse('SUPABASE_PUBLISHABLE_KEY=sb_publishable_1').hasBackend,
      isFalse,
    );
  });
}
