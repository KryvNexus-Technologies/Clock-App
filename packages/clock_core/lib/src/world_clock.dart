import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'models.dart';

/// A city shown on the world clock screen.
class WorldClockCity {
  const WorldClockCity({
    required this.id,
    required this.name,
    required this.country,
    required this.timeZone,
  });

  /// Stable identifier used for persistence (for example `"new-york"`).
  final String id;

  /// City name shown in the list.
  final String name;

  /// Country or region shown under the city name.
  final String country;

  /// IANA time zone name such as `"Asia/Kolkata"`.
  final String timeZone;
}

/// A city's local wall-clock time at one instant.
class CityTime {
  const CityTime({
    required this.hour,
    required this.minute,
    required this.second,
    required this.weekday,
    required this.dayOffset,
    required this.utcOffset,
    required this.abbreviation,
  });

  /// Hour of the day in the city, 0..23.
  final int hour;

  /// Minute of the hour in the city, 0..59.
  final int minute;

  /// Second of the minute in the city, 0..59.
  final int second;

  /// Weekday in the city (1 = Monday .. 7 = Sunday).
  final int weekday;

  /// City calendar day relative to local calendar day:
  /// `-1` yesterday, `0` today, `1` tomorrow.
  final int dayOffset;

  /// City UTC offset at this instant (includes daylight saving when active).
  final Duration utcOffset;

  /// Short zone name reported by the time zone database.
  final String abbreviation;

  /// City time as a [ClockTime].
  ClockTime get time => ClockTime(hour, minute);

  @override
  bool operator ==(Object other) =>
      other is CityTime &&
      other.hour == hour &&
      other.minute == minute &&
      other.second == second &&
      other.weekday == weekday &&
      other.dayOffset == dayOffset &&
      other.utcOffset == utcOffset &&
      other.abbreviation == abbreviation;

  @override
  int get hashCode => Object.hash(
    hour,
    minute,
    second,
    weekday,
    dayOffset,
    utcOffset,
    abbreviation,
  );
}

bool _timeZonesInitialized = false;

/// Loads the bundled IANA time zone database.
///
/// Safe to call more than once. Call it once at app startup, or let
/// [cityTimeAt] load it lazily on first use.
void initWorldClockData() {
  if (_timeZonesInitialized) return;
  tzdata.initializeTimeZones();
  _timeZonesInitialized = true;
}

/// Computes the local time in [city] at the same moment as [localInstant].
///
/// [localInstant] is normally just `DateTime.now()`. `instant` may be any
/// [DateTime] representing that same moment; it is converted to UTC
/// internally, so passing `localInstant` works for both arguments.
CityTime cityTimeAt(
  WorldClockCity city, {
  required DateTime instant,
  required DateTime localInstant,
}) {
  initWorldClockData();
  final location = tz.getLocation(city.timeZone);
  final cityNow = tz.TZDateTime.from(instant.toUtc(), location);

  final cityDate = DateTime.utc(cityNow.year, cityNow.month, cityNow.day);
  final localDate = DateTime.utc(
    localInstant.year,
    localInstant.month,
    localInstant.day,
  );

  return CityTime(
    hour: cityNow.hour,
    minute: cityNow.minute,
    second: cityNow.second,
    weekday: cityNow.weekday,
    dayOffset: cityDate.difference(localDate).inDays,
    utcOffset: cityNow.timeZoneOffset,
    abbreviation: cityNow.timeZoneName,
  );
}

/// Finds a city by its [id], or returns `null` when unknown.
WorldClockCity? worldClockCityById(String id) {
  for (final city in kWorldClockCities) {
    if (city.id == id) return city;
  }
  return null;
}

/// Filters [cities] by city name, country or time zone.
///
/// Matching is case-insensitive and ignores leading/trailing spaces. An empty
/// query returns every city.
List<WorldClockCity> searchWorldClockCities(
  String query, {
  List<WorldClockCity> cities = kWorldClockCities,
}) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) return List.unmodifiable(cities);

  return cities
      .where(
        (city) =>
            city.name.toLowerCase().contains(needle) ||
            city.country.toLowerCase().contains(needle) ||
            city.timeZone.toLowerCase().contains(needle),
      )
      .toList(growable: false);
}

/// Built-in offline catalogue of major world cities.
const List<WorldClockCity> kWorldClockCities = [
  WorldClockCity(
    id: 'new-delhi',
    name: 'New Delhi',
    country: 'India',
    timeZone: 'Asia/Kolkata',
  ),
  WorldClockCity(
    id: 'mumbai',
    name: 'Mumbai',
    country: 'India',
    timeZone: 'Asia/Kolkata',
  ),
  WorldClockCity(
    id: 'kolkata',
    name: 'Kolkata',
    country: 'India',
    timeZone: 'Asia/Kolkata',
  ),
  WorldClockCity(
    id: 'bengaluru',
    name: 'Bengaluru',
    country: 'India',
    timeZone: 'Asia/Kolkata',
  ),
  WorldClockCity(
    id: 'karachi',
    name: 'Karachi',
    country: 'Pakistan',
    timeZone: 'Asia/Karachi',
  ),
  WorldClockCity(
    id: 'dhaka',
    name: 'Dhaka',
    country: 'Bangladesh',
    timeZone: 'Asia/Dhaka',
  ),
  WorldClockCity(
    id: 'kathmandu',
    name: 'Kathmandu',
    country: 'Nepal',
    timeZone: 'Asia/Kathmandu',
  ),
  WorldClockCity(
    id: 'colombo',
    name: 'Colombo',
    country: 'Sri Lanka',
    timeZone: 'Asia/Colombo',
  ),
  WorldClockCity(
    id: 'dubai',
    name: 'Dubai',
    country: 'United Arab Emirates',
    timeZone: 'Asia/Dubai',
  ),
  WorldClockCity(
    id: 'riyadh',
    name: 'Riyadh',
    country: 'Saudi Arabia',
    timeZone: 'Asia/Riyadh',
  ),
  WorldClockCity(
    id: 'tehran',
    name: 'Tehran',
    country: 'Iran',
    timeZone: 'Asia/Tehran',
  ),
  WorldClockCity(
    id: 'istanbul',
    name: 'Istanbul',
    country: 'Türkiye',
    timeZone: 'Europe/Istanbul',
  ),
  WorldClockCity(
    id: 'moscow',
    name: 'Moscow',
    country: 'Russia',
    timeZone: 'Europe/Moscow',
  ),
  WorldClockCity(
    id: 'london',
    name: 'London',
    country: 'United Kingdom',
    timeZone: 'Europe/London',
  ),
  WorldClockCity(
    id: 'paris',
    name: 'Paris',
    country: 'France',
    timeZone: 'Europe/Paris',
  ),
  WorldClockCity(
    id: 'berlin',
    name: 'Berlin',
    country: 'Germany',
    timeZone: 'Europe/Berlin',
  ),
  WorldClockCity(
    id: 'madrid',
    name: 'Madrid',
    country: 'Spain',
    timeZone: 'Europe/Madrid',
  ),
  WorldClockCity(
    id: 'rome',
    name: 'Rome',
    country: 'Italy',
    timeZone: 'Europe/Rome',
  ),
  WorldClockCity(
    id: 'amsterdam',
    name: 'Amsterdam',
    country: 'Netherlands',
    timeZone: 'Europe/Amsterdam',
  ),
  WorldClockCity(
    id: 'stockholm',
    name: 'Stockholm',
    country: 'Sweden',
    timeZone: 'Europe/Stockholm',
  ),
  WorldClockCity(
    id: 'warsaw',
    name: 'Warsaw',
    country: 'Poland',
    timeZone: 'Europe/Warsaw',
  ),
  WorldClockCity(
    id: 'athens',
    name: 'Athens',
    country: 'Greece',
    timeZone: 'Europe/Athens',
  ),
  WorldClockCity(
    id: 'cairo',
    name: 'Cairo',
    country: 'Egypt',
    timeZone: 'Africa/Cairo',
  ),
  WorldClockCity(
    id: 'lagos',
    name: 'Lagos',
    country: 'Nigeria',
    timeZone: 'Africa/Lagos',
  ),
  WorldClockCity(
    id: 'nairobi',
    name: 'Nairobi',
    country: 'Kenya',
    timeZone: 'Africa/Nairobi',
  ),
  WorldClockCity(
    id: 'johannesburg',
    name: 'Johannesburg',
    country: 'South Africa',
    timeZone: 'Africa/Johannesburg',
  ),
  WorldClockCity(
    id: 'new-york',
    name: 'New York',
    country: 'United States',
    timeZone: 'America/New_York',
  ),
  WorldClockCity(
    id: 'los-angeles',
    name: 'Los Angeles',
    country: 'United States',
    timeZone: 'America/Los_Angeles',
  ),
  WorldClockCity(
    id: 'chicago',
    name: 'Chicago',
    country: 'United States',
    timeZone: 'America/Chicago',
  ),
  WorldClockCity(
    id: 'toronto',
    name: 'Toronto',
    country: 'Canada',
    timeZone: 'America/Toronto',
  ),
  WorldClockCity(
    id: 'vancouver',
    name: 'Vancouver',
    country: 'Canada',
    timeZone: 'America/Vancouver',
  ),
  WorldClockCity(
    id: 'mexico-city',
    name: 'Mexico City',
    country: 'Mexico',
    timeZone: 'America/Mexico_City',
  ),
  WorldClockCity(
    id: 'sao-paulo',
    name: 'São Paulo',
    country: 'Brazil',
    timeZone: 'America/Sao_Paulo',
  ),
  WorldClockCity(
    id: 'buenos-aires',
    name: 'Buenos Aires',
    country: 'Argentina',
    timeZone: 'America/Argentina/Buenos_Aires',
  ),
  WorldClockCity(
    id: 'honolulu',
    name: 'Honolulu',
    country: 'United States',
    timeZone: 'Pacific/Honolulu',
  ),
  WorldClockCity(
    id: 'bangkok',
    name: 'Bangkok',
    country: 'Thailand',
    timeZone: 'Asia/Bangkok',
  ),
  WorldClockCity(
    id: 'jakarta',
    name: 'Jakarta',
    country: 'Indonesia',
    timeZone: 'Asia/Jakarta',
  ),
  WorldClockCity(
    id: 'singapore',
    name: 'Singapore',
    country: 'Singapore',
    timeZone: 'Asia/Singapore',
  ),
  WorldClockCity(
    id: 'kuala-lumpur',
    name: 'Kuala Lumpur',
    country: 'Malaysia',
    timeZone: 'Asia/Kuala_Lumpur',
  ),
  WorldClockCity(
    id: 'hong-kong',
    name: 'Hong Kong',
    country: 'China',
    timeZone: 'Asia/Hong_Kong',
  ),
  WorldClockCity(
    id: 'shanghai',
    name: 'Shanghai',
    country: 'China',
    timeZone: 'Asia/Shanghai',
  ),
  WorldClockCity(
    id: 'beijing',
    name: 'Beijing',
    country: 'China',
    timeZone: 'Asia/Shanghai',
  ),
  WorldClockCity(
    id: 'tokyo',
    name: 'Tokyo',
    country: 'Japan',
    timeZone: 'Asia/Tokyo',
  ),
  WorldClockCity(
    id: 'seoul',
    name: 'Seoul',
    country: 'South Korea',
    timeZone: 'Asia/Seoul',
  ),
  WorldClockCity(
    id: 'sydney',
    name: 'Sydney',
    country: 'Australia',
    timeZone: 'Australia/Sydney',
  ),
  WorldClockCity(
    id: 'melbourne',
    name: 'Melbourne',
    country: 'Australia',
    timeZone: 'Australia/Melbourne',
  ),
  WorldClockCity(
    id: 'perth',
    name: 'Perth',
    country: 'Australia',
    timeZone: 'Australia/Perth',
  ),
  WorldClockCity(
    id: 'auckland',
    name: 'Auckland',
    country: 'New Zealand',
    timeZone: 'Pacific/Auckland',
  ),
];
