import '../../domain/services.dart';
import 'demo_place_source.dart';

/// What the weather in Köln is typically like in each month. These are
/// rounded long-term averages typed in by hand, not a forecast, and
/// [WeatherOutlook.isForecast] says so. A real weather source replaces
/// this once one with commercial terms is chosen.
class SeasonalWeatherSource implements WeatherSource {
  const SeasonalWeatherSource();

  // Typical daily low and high in °C, January to December.
  static const _lows = [0, 0, 3, 5, 9, 12, 14, 14, 11, 7, 4, 1];
  static const _highs = [5, 7, 11, 15, 19, 22, 24, 24, 20, 15, 9, 6];

  @override
  Future<WeatherOutlook> outlook(String city, DateTime day) async {
    if (demoCityFor(city) == null) {
      throw WeatherUnavailableException('No seasonal data for $city');
    }
    final low = _lows[day.month - 1];
    final high = _highs[day.month - 1];
    final kind = high < 12
        ? WeatherKind.cold
        : high < 20
        ? WeatherKind.mild
        : WeatherKind.warm;
    return WeatherOutlook(
      kind: kind,
      lowC: low,
      highC: high,
      isForecast: false,
    );
  }
}
