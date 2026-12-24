import '../../domain/outing.dart';
import '../../domain/profile.dart';
import '../../domain/services.dart';

/// Keeps the profile in memory. Everything is gone when the app restarts;
/// Stage 2 replaces this with the backend.
class InMemoryProfileRepository implements ProfileRepository {
  InMemoryProfileRepository([this._profile = const Profile()]);

  Profile _profile;

  @override
  Future<Profile> load() async => _profile;

  @override
  Future<void> save(Profile profile) async {
    _profile = profile;
  }

  @override
  Future<void> clear() async {
    _profile = const Profile();
  }
}

/// Keeps chosen outings in memory. Gone when the app restarts.
class InMemoryOutingRepository implements OutingRepository {
  final List<Outing> _outings = [];

  @override
  Future<List<Outing>> load() async => List.unmodifiable(_outings);

  @override
  Future<void> save(Outing outing) async {
    final index = _outings.indexWhere((o) => o.id == outing.id);
    if (index == -1) {
      _outings.add(outing);
    } else {
      _outings[index] = outing;
    }
  }

  @override
  Future<void> clear() async {
    _outings.clear();
  }
}
