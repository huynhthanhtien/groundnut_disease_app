import 'dart:convert';
import 'dart:io';

typedef WeatherLocation = ({String name, double latitude, double longitude});

class WeatherDay {
  const WeatherDay(this.date, this.low, this.high, this.rainChance);
  final String date;
  final int? low;
  final int? high;
  final int? rainChance;
}

class GardenWeather {
  const GardenWeather({
    required this.temperature,
    required this.humidity,
    required this.wind,
    required this.code,
    required this.days,
    required this.localTime,
  });

  final int temperature;
  final int humidity;
  final int wind;
  final int code;
  final List<WeatherDay> days;
  final String localTime;

  String get condition => switch (code) {
    0 => 'Trời quang',
    1 || 2 => 'Nắng gián đoạn',
    3 => 'Nhiều mây',
    45 || 48 => 'Sương mù',
    >= 95 => 'Có dông',
    >= 85 => 'Mưa rào tuyết',
    >= 80 => 'Mưa rào',
    >= 71 => 'Có tuyết',
    >= 51 => 'Có mưa',
    _ => 'Chưa rõ',
  };

  String get careTip {
    if (code >= 95 || (days.firstOrNull?.rainChance ?? 0) >= 60) {
      return 'Kiểm tra rãnh thoát nước và độ ẩm đất trước khi tưới.';
    }
    if (humidity >= 80) {
      return 'Kiểm tra đốm lá và gỉ sắt ở các chỗ tán rậm, ẩm lâu.';
    }
    return 'Kiểm tra độ ẩm vùng rễ, nhất là nếu đậu phộng đang ra hoa hoặc đâm tia.';
  }

  factory GardenWeather.fromJson(Map<String, dynamic> json) {
    final current = json['current'] as Map<String, dynamic>;
    final daily = json['daily'] as Map<String, dynamic>;
    final dates = (daily['time'] as List).cast<String>();
    int? value(String key, int index) =>
        ((daily[key] as List)[index] as num?)?.round();
    return GardenWeather(
      temperature: (current['temperature_2m'] as num).round(),
      humidity: (current['relative_humidity_2m'] as num).round(),
      wind: (current['wind_speed_10m'] as num).round(),
      code: (current['weather_code'] as num).toInt(),
      localTime: current['time'] as String,
      days: [
        for (int i = 0; i < dates.length; i++)
          WeatherDay(
            dates[i],
            value('temperature_2m_min', i),
            value('temperature_2m_max', i),
            value('precipitation_probability_max', i),
          ),
      ],
    );
  }
}

class WeatherService {
  const WeatherService();

  Future<List<WeatherLocation>> search(String query) async {
    final parts = query.split(',');
    if (parts.length == 2) {
      final lat = double.tryParse(parts[0].trim());
      final lon = double.tryParse(parts[1].trim());
      if (lat != null && lon != null && lat.abs() <= 90 && lon.abs() <= 180) {
        return [
          (
            name: '${lat.toStringAsFixed(3)}, ${lon.toStringAsFixed(3)}',
            latitude: lat,
            longitude: lon,
          ),
        ];
      }
    }
    final json = await _get(
      Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
        'name': query,
        'count': '8',
        'language': 'vi',
        'countryCode': 'VN',
      }),
    );
    final results =
        (json['results'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
    return [
      for (final place in results)
        (
          name: {
            place['name'],
            place['admin2'],
            place['admin1'],
          }.whereType<String>().join(', '),
          latitude: (place['latitude'] as num).toDouble(),
          longitude: (place['longitude'] as num).toDouble(),
        ),
    ];
  }

  Future<GardenWeather> forecast(
    WeatherLocation place,
  ) async => GardenWeather.fromJson(
    await _get(
      Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': place.latitude.toString(),
        'longitude': place.longitude.toString(),
        'timezone': 'auto',
        'forecast_days': '3',
        'current':
            'temperature_2m,relative_humidity_2m,wind_speed_10m,weather_code',
        'daily': 'temperature_2m_min,temperature_2m_max,precipitation_probability_max',
      }),
    ),
  );

  Future<Map<String, dynamic>> _get(Uri uri) async {
    final timeout = const Duration(seconds: 10);
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      final request = await client.getUrl(uri).timeout(timeout);
      final response = await request.close().timeout(timeout);
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('Weather HTTP ${response.statusCode}', uri: uri);
      }
      final body = await response
          .transform(utf8.decoder)
          .join()
          .timeout(timeout);
      return jsonDecode(body) as Map<String, dynamic>;
    } finally {
      client.close(force: true);
    }
  }
}
