import 'package:supabase_flutter/supabase_flutter.dart' hide StorageException;

import '../../domain/profile.dart';
import '../../domain/services.dart';
import 'profile_json.dart';

/// Keeps the profile in the Supabase database, through the three functions
/// of supabase/migrations: load_profile, save_profile and delete_my_data.
/// They act on the rows of the signed-in user only, guests included.
class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this._client, {required this._ensureSession});

  final SupabaseClient _client;

  /// Starts a guest session when there is none yet.
  final Future<void> Function() _ensureSession;

  @override
  Future<Profile> load() => _guard(() async {
    await _ensureSession();
    final Object? stored = await _client.rpc('load_profile');
    return stored == null ? const Profile() : profileFromJson(stored);
  });

  @override
  Future<void> save(Profile profile) => _guard(() async {
    await _ensureSession();
    await _client.rpc('save_profile', params: {'p': profileToJson(profile)});
  });

  @override
  Future<void> clear() => _guard(() async {
    // Without a session nothing was ever stored for this phone.
    if (_client.auth.currentSession == null) return;
    await _client.rpc('delete_my_data');
  });

  /// Offline, a server error, a refused call or an unreadable answer: for
  /// the app they are all "storage does not work right now".
  static Future<T> _guard<T>(Future<T> Function() body) async {
    try {
      return await body();
    } on Exception catch (error) {
      throw StorageException('$error');
    }
  }
}
