import '../../domain/services.dart';

/// Returns "Köln" for the spellings people type for it.
String? demoCityFor(String typed) {
  final t = typed.trim().toLowerCase();
  const koeln = {'köln', 'koeln', 'koln', 'cologne', 'kölle'};
  return koeln.contains(t) ? 'Köln' : null;
}

/// A fixed list of cities. The demo engine only has places for the first.
class DemoPlaceSource implements PlaceSource {
  const DemoPlaceSource();

  static const _cities = [
    'Köln',
    'Düsseldorf',
    'Dortmund',
    'Essen',
    'Bonn',
    'Wuppertal',
    'Lüdenscheid',
    'Hagen',
    'Berlin',
    'Hamburg',
    'München',
    'Frankfurt am Main',
  ];

  @override
  Future<List<String>> cities(String typed) async {
    final t = _fold(typed.trim());
    if (t.isEmpty) return _cities.take(4).toList();
    if (demoCityFor(typed) != null) return const ['Köln'];
    return [
      for (final c in _cities)
        if (_fold(c).startsWith(t)) c,
    ];
  }

  static String _fold(String s) => s
      .toLowerCase()
      .replaceAll('ö', 'o')
      .replaceAll('ü', 'u')
      .replaceAll('ä', 'a')
      .replaceAll('ß', 'ss');
}
