import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:groundnut_disease_app/models/garden.dart';
import 'package:groundnut_disease_app/models/history_entry.dart';
import 'package:groundnut_disease_app/services/handbook_assistant.dart';
import 'package:groundnut_disease_app/services/photo_quality.dart';
import 'package:groundnut_disease_app/services/weather_service.dart';

void main() {
  test('old scans still load and can be assigned to a garden', () {
    final old = HistoryEntry.fromJson({
      'id': '1',
      'imagePath': '/old/path.jpg',
      'imageWidth': 100,
      'imageHeight': 100,
      'detections': [],
      'savedAt': '2026-10-01T08:00:00',
      'note': 'Luống cũ',
    });
    expect(old.gardenId, isNull);
    expect(old.guidance, isEmpty);
    final moved = old.copyWith(gardenId: 'garden-1', changeGarden: true);
    final reloaded = HistoryEntry.fromJson(moved.toJson());
    expect(reloaded.gardenId, 'garden-1');
    expect(reloaded.note, 'Luống cũ');
  });

  test('photo checks reject corrupt, dark and featureless images', () {
    expect(photoQualityIssue(Uint8List(4)), contains('Không đọc được'));
    final image = img.Image(width: 300, height: 300);
    expect(photoQualityIssue(img.encodeJpg(image)), contains('quá tối'));
    img.fill(image, color: img.ColorRgb8(128, 128, 128));
    expect(photoQualityIssue(img.encodePng(image)), contains('bị mờ'));
    final fieldPhoto = File('assets/handbook/field.jpg').readAsBytesSync();
    expect(photoQualityIssue(fieldPhoto), isNull);
  });

  test('offline answer cites a guide and can use the selected garden', () {
    expect(
      answerFromHandbook('benh heo xanh co dau hieu gi?').disease?.label,
      'bacterial-wilt',
    );
    final garden = Garden(
      id: 'g',
      name: 'Ruộng trên',
      area: 500,
      variety: 'L14',
      sownAt: DateTime(2026, 10, 1),
      location: 'Tây Sơn',
    );
    final report = answerFromHandbook(
      'Vườn của tôi cần làm gì?',
      garden: garden,
      now: DateTime(2026, 11, 19),
    );
    expect(report.text, contains('Ruộng trên'));
    expect(report.article?.id, 'pegging');
    expect(
      answerFromHandbook('Chăm sóc lúc đâm tia thế nào?').article?.id,
      'pegging',
    );
  });

  test('missing rain chance stays unknown in a forecast', () {
    final forecast = GardenWeather.fromJson({
      'current': {
        'time': '2026-11-26T15:00',
        'temperature_2m': 29.2,
        'relative_humidity_2m': 76,
        'wind_speed_10m': 8.5,
        'weather_code': 2,
      },
      'daily': {
        'time': ['2026-11-26', '2026-11-27'],
        'temperature_2m_min': [24.1, 22.9],
        'temperature_2m_max': [30.3, 29.5],
        'precipitation_probability_max': [null, 80],
      },
    });
    expect(forecast.days.first.rainChance, isNull);
    expect(forecast.days.last.rainChance, 80);
    expect(forecast.condition, 'Nắng gián đoạn');
  });
}
