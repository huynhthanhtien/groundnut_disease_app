import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'weather_service.dart';

/// Small user preferences persisted as `<app documents>/settings.json`.
/// Falls back to in-memory defaults when storage isn't available.
class AppSettings extends ChangeNotifier {
  AppSettings._();

  static final AppSettings instance = AppSettings._();

  File? _file;
  Future<void> _writing = Future.value();

  bool _onboardingDone = false;
  String _extensionName = '';
  String _extensionPhone = '';
  final Map<String, WeatherLocation> _weatherPlaces = {};

  WeatherLocation? weatherPlaceFor(String? gardenId) => _weatherPlaces[gardenId ?? ''];

  Future<void> setWeatherPlace(String? gardenId, WeatherLocation place) async {
    _weatherPlaces[gardenId ?? ''] = place;
    await _persist();
  }

  /// Whether the photo-tips + disclaimer intro has been dismissed once.
  bool get onboardingDone => _onboardingDone;

  /// The user's local agricultural extension / plant-protection station.
  /// Entered by the user — the app ships no phone numbers of its own.
  String get extensionName => _extensionName;
  String get extensionPhone => _extensionPhone;

  Future<void> load() async {
    try {
      final Directory docs = await getApplicationDocumentsDirectory();
      _file = File(p.join(docs.path, 'settings.json'));
      if (await _file!.exists()) {
        final Map<String, dynamic> raw = jsonDecode(await _file!.readAsString()) as Map<String, dynamic>;
        _onboardingDone = raw['onboardingDone'] as bool? ?? false;
        _extensionName = raw['extensionName'] as String? ?? '';
        _extensionPhone = raw['extensionPhone'] as String? ?? '';
        final places = raw['weatherPlaces'] as Map<String, dynamic>? ?? {};
        _weatherPlaces.clear();
        for (final MapEntry(key: key, value: place) in places.entries) {
          if (place case {'name': final String name, 'latitude': final num lat, 'longitude': final num lon}) {
            _weatherPlaces[key] = (name: name, latitude: lat.toDouble(), longitude: lon.toDouble());
          }
        }
      }
    } catch (e) {
      debugPrint('AppSettings: storage unavailable, using defaults ($e)');
      _file = null;
    }
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    _onboardingDone = true;
    await _persist();
  }

  Future<void> setExtensionContact({required String name, required String phone}) async {
    _extensionName = name.trim();
    _extensionPhone = phone.trim();
    await _persist();
  }

  Future<void> _persist() async {
    notifyListeners();
    final file = _file;
    if (file == null) return;
    final operation = _writing.then((_) async {
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsString(jsonEncode({
        'onboardingDone': _onboardingDone,
        'extensionName': _extensionName,
        'extensionPhone': _extensionPhone,
        'weatherPlaces': {
          for (final MapEntry(key: key, value: place) in _weatherPlaces.entries)
            key: {'name': place.name, 'latitude': place.latitude, 'longitude': place.longitude},
        },
      }), flush: true);
      await tmp.rename(file.path);
    });
    _writing = operation.catchError((Object e) => debugPrint('AppSettings: write failed ($e)'));
    await operation;
  }
}
