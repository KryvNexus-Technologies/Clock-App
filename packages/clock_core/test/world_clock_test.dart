import 'package:clock_core/clock_core.dart';
import 'package:test/test.dart';

void main() {
  setUpAll(initWorldClockData);

  WorldClockCity city(String id) {
    final city = worldClockCityById(id);
    expect(city, isNotNull, reason: 'missing city "$id"');
    return city!;
  }

  group('cityTimeAt', () {
    test('converts a UTC instant into a half-hour offset zone', () {
      final instant = DateTime.utc(2026, 1, 15, 12, 0);
      final time = cityTimeAt(
        city('new-delhi'),
        instant: instant,
        localInstant: instant,
      );

      expect(time.hour, 17);
      expect(time.minute, 30);
      expect(time.second, 0);
      expect(time.time, const ClockTime(17, 30));
      expect(time.dayOffset, 0);
      expect(time.utcOffset, const Duration(hours: 5, minutes: 30));
    });

    test('applies daylight saving time when active', () {
      final newYork = city('new-york');

      final winter = cityTimeAt(
        newYork,
        instant: DateTime.utc(2026, 1, 15, 12, 0),
        localInstant: DateTime.utc(2026, 1, 15, 12, 0),
      );
      expect(winter.hour, 7);
      expect(winter.utcOffset, const Duration(hours: -5));

      final summer = cityTimeAt(
        newYork,
        instant: DateTime.utc(2026, 7, 15, 12, 0),
        localInstant: DateTime.utc(2026, 7, 15, 12, 0),
      );
      expect(summer.hour, 8);
      expect(summer.utcOffset, const Duration(hours: -4));
    });

    test('reports calendar day offset relative to local date', () {
      final instant = DateTime.utc(2026, 1, 15, 20, 0);
      final localInstant = DateTime.utc(2026, 1, 15, 20, 0);

      final tokyo = cityTimeAt(
        city('tokyo'),
        instant: instant,
        localInstant: localInstant,
      );
      expect(tokyo.hour, 5); // 20:00 UTC + 9h = 05:00 next day
      expect(tokyo.dayOffset, 1);
      expect(tokyo.weekday, DateTime.friday);

      final newYork = cityTimeAt(
        city('new-york'),
        instant: instant,
        localInstant: localInstant,
      );
      expect(newYork.hour, 15); // 20:00 UTC - 5h = 15:00 same day
      expect(newYork.dayOffset, 0);

      final honolulu = cityTimeAt(
        city('honolulu'),
        instant: instant,
        localInstant: localInstant,
      );
      expect(honolulu.hour, 10); // 20:00 UTC - 10h = 10:00 same day
      expect(honolulu.dayOffset, 0);
    });

    test('local instant after midnight can make another zone yesterday', () {
      final instant = DateTime.utc(2026, 1, 15, 3, 0); // 08:30 in New Delhi
      final localInstant = DateTime.utc(2026, 1, 15, 3, 0);

      // 03:00 UTC is still 14 Jan in Los Angeles (UTC-8 in January).
      final la = cityTimeAt(
        city('los-angeles'),
        instant: instant,
        localInstant: localInstant,
      );
      expect(la.hour, 19);
      expect(la.dayOffset, -1);
    });

    test('includes seconds', () {
      final instant = DateTime.utc(2026, 1, 15, 12, 0, 45);
      final time = cityTimeAt(
        city('london'),
        instant: instant,
        localInstant: instant,
      );
      expect(time.second, 45);
    });

    test('works for every city in the catalogue', () {
      final instant = DateTime.utc(2026, 6, 15, 12, 0);
      for (final city in kWorldClockCities) {
        expect(
          () => cityTimeAt(city, instant: instant, localInstant: instant),
          returnsNormally,
          reason: 'failed for ${city.id} (${city.timeZone})',
        );
      }
    });
  });

  group('catalogue helpers', () {
    test('city ids are unique', () {
      final ids = kWorldClockCities.map((c) => c.id).toList();
      expect(ids.toSet().length, ids.length);
    });

    test('worldClockCityById finds known cities and rejects unknown ones', () {
      expect(worldClockCityById('london')?.name, 'London');
      expect(worldClockCityById('atlantis'), isNull);
    });

    test('search matches name, country and time zone case-insensitively', () {
      expect(searchWorldClockCities('  DELHI ').single.id, 'new-delhi');
      expect(
        searchWorldClockCities('japan').map((c) => c.id),
        contains('tokyo'),
      );
      expect(searchWorldClockCities('america/new_york').single.id, 'new-york');
      expect(searchWorldClockCities('zzzz'), isEmpty);
      expect(searchWorldClockCities(''), hasLength(kWorldClockCities.length));
    });
  });
}
