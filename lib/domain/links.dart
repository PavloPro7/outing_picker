/// Links the app builds itself. Pure functions, so they can be tested.
library;

/// A Google Maps search for [place] in [city]. Opens the Maps app or the
/// browser. It needs no API key and shows no Google data inside the app.
Uri mapsSearchLink(String place, String city) => Uri.https(
  'www.google.com',
  '/maps/search/',
  {'api': '1', 'query': '$place, $city'},
);
