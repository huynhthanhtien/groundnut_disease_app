import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/garden.dart';

class GardenStore extends ChangeNotifier {
  GardenStore._();

  static final instance = GardenStore._();

  File? _file;
  Future<void> _pending = Future.value();
  List<Garden> _gardens = [];
  List<GardenActivity> _activities = [];
  String? _activeId;

  List<Garden> get gardens => List.unmodifiable(_gardens);
  List<GardenActivity> get activities => List.unmodifiable(_activities);
  Garden? get activeGarden => byId(_activeId);

  Garden? byId(String? id) {
    for (final garden in _gardens) {
      if (garden.id == id) return garden;
    }
    return null;
  }

  Future<void> load() async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      _file = File(p.join(docs.path, 'gardens.json'));
      if (!await _file!.exists()) return;
      final json =
          jsonDecode(await _file!.readAsString()) as Map<String, dynamic>;
      final gardens = (json['gardens'] as List)
          .cast<Map<String, dynamic>>()
          .map(Garden.fromJson)
          .toList();
      final activities = (json['activities'] as List)
          .cast<Map<String, dynamic>>()
          .map(GardenActivity.fromJson)
          .toList();
      _gardens = gardens;
      _activities = activities;
      _activeId = byId(json['activeId'] as String?)?.id;
      notifyListeners();
    } catch (e) {
      debugPrint('GardenStore: read failed ($e)');
    }
  }

  Future<void> saveGarden(Garden garden) => _update(
    () => (
      gardens: [..._gardens.where((item) => item.id != garden.id), garden],
      activities: _activities,
      activeId: garden.id,
    ),
  );

  Future<void> selectGarden(String? id) => _update(
    () => (gardens: _gardens, activities: _activities, activeId: byId(id)?.id),
  );

  Future<void> addActivity(GardenActivity activity) => _update(
    () => (
      gardens: _gardens,
      activities: [..._activities, activity],
      activeId: _activeId,
    ),
  );

  Future<void> setActivityDone(String id, bool done) => _update(
    () => (
      gardens: _gardens,
      activities: [
        for (final item in _activities)
          item.id == id ? item.withDone(done) : item,
      ],
      activeId: _activeId,
    ),
  );

  Future<void> _update(
    ({List<Garden> gardens, List<GardenActivity> activities, String? activeId})
    Function()
    change,
  ) {
    Future<void> perform() async {
      final next = change();
      final file = _file;
      if (file != null) {
        final temp = File('${file.path}.tmp');
        await temp.writeAsString(
          jsonEncode({
            'gardens': next.gardens.map((garden) => garden.toJson()).toList(),
            'activities': next.activities.map((item) => item.toJson()).toList(),
            'activeId': next.activeId,
          }),
          flush: true,
        );
        await temp.rename(file.path);
      }
      _gardens = next.gardens;
      _activities = next.activities;
      _activeId = next.activeId;
      notifyListeners();
    }

    if (_file == null) return perform();
    final operation = _pending.then((_) => perform());
    _pending = operation.catchError(
      (Object e) => debugPrint('GardenStore: write failed ($e)'),
    );
    return operation;
  }
}
