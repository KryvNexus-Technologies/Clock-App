import 'dart:async';

import 'package:clock_core/clock_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Holds the cities pinned to the world clock and persists them on device.
class WorldClockController extends ChangeNotifier {
  WorldClockController(this._prefs) {
    final savedIds = _prefs.getStringList(_storageKey);
    final ids = savedIds ?? _defaultCityIds;

    final loaded = <WorldClockCity>[];
    for (final id in ids) {
      final city = worldClockCityById(id);
      if (city != null) loaded.add(city);
    }
    _cities = loaded;
  }

  static const String _storageKey = 'worldClock.cityIds';
  static const List<String> _defaultCityIds = ['new-york', 'london', 'tokyo'];

  final SharedPreferences _prefs;
  late List<WorldClockCity> _cities;

  /// Cities currently shown on the world clock, in display order.
  List<WorldClockCity> get cities => List.unmodifiable(_cities);

  /// Whether the user has removed every city.
  bool get isEmpty => _cities.isEmpty;

  /// Whether [id] is already pinned.
  bool contains(String id) => _cities.any((city) => city.id == id);

  /// Catalogue cities that are not pinned yet.
  List<WorldClockCity> get availableCities {
    final selected = _cities.map((city) => city.id).toSet();
    return [
      for (final city in kWorldClockCities)
        if (!selected.contains(city.id)) city,
    ];
  }

  /// Pins [city]. Returns `false` if it was already pinned.
  bool addCity(WorldClockCity city) {
    if (contains(city.id)) return false;
    _cities = [..._cities, city];
    _persist();
    notifyListeners();
    return true;
  }

  /// Removes the city with [id]. Returns `false` if it was not pinned.
  bool removeCity(String id) {
    final next = [
      for (final city in _cities)
        if (city.id != id) city,
    ];
    if (next.length == _cities.length) return false;
    _cities = next;
    _persist();
    notifyListeners();
    return true;
  }

  void _persist() {
    unawaited(
      _prefs.setStringList(_storageKey, [for (final city in _cities) city.id]),
    );
  }
}
