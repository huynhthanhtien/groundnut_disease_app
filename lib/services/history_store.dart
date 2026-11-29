import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../data/disease_info.dart';
import '../models/detection.dart';
import '../models/history_entry.dart';
import 'scan_analysis.dart';

/// Photos and their index are stored in the app's documents directory.
class HistoryStore extends ChangeNotifier {
  HistoryStore._();

  static final HistoryStore instance = HistoryStore._();

  List<HistoryEntry> _entries = [];
  Directory? _dir;
  Future<void> _writing = Future.value();

  List<HistoryEntry> get entries => List.unmodifiable(_entries.reversed);

  File get _indexFile => File(p.join(_dir!.path, 'index.json'));

  Future<void> load() async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      _dir = await Directory(p.join(docs.path, 'history'))
          .create(recursive: true);
      if (await _indexFile.exists()) {
        final raw =
            jsonDecode(await _indexFile.readAsString()) as List<dynamic>;
        _entries = raw
            .map((item) => HistoryEntry.fromJson(item as Map<String, dynamic>))
            .where((entry) => File(entry.imagePath).existsSync())
            .toList();
      }
    } catch (e) {
      debugPrint('HistoryStore: read failed ($e)');
    }
    notifyListeners();
  }

  Future<HistoryEntry> save({
    required Uint8List imageBytes,
    required int imageWidth,
    required int imageHeight,
    required List<Detection> detections,
    String note = '',
    String? gardenId,
  }) => _serialize(() async {
    final now = DateTime.now();
    final id = now.microsecondsSinceEpoch.toString();
    final dir = _dir ?? await Directory.systemTemp.createTemp('history');
    final photo = File(p.join(dir.path, '$id.jpg'));
    final analysis = ScanAnalysis.of(detections, imageWidth, imageHeight);
    final info = analysis.isConfident
        ? diseaseInfoFor(analysis.primary!.className)
        : null;
    final entry = HistoryEntry(
      id: id,
      imagePath: photo.path,
      imageWidth: imageWidth,
      imageHeight: imageHeight,
      detections: detections,
      savedAt: now,
      note: note.trim(),
      gardenId: gardenId,
      guidance: info == null
          ? ['Chụp lại ảnh rõ nét hoặc nhờ cán bộ khuyến nông kiểm tra mẫu.']
          : [
              for (final step in info.steps) '${step.title}. ${step.body}',
              ...info.prevention,
            ],
    );
    try {
      await photo.writeAsBytes(imageBytes, flush: true);
      await _replace([..._entries, entry]);
    } catch (_) {
      await _deletePhoto(photo);
      rethrow;
    }
    return entry;
  });

  Future<void> delete(String id) => _serialize(() async {
    final entry = byId(id);
    if (entry == null) return;
    await _replace(_entries.where((item) => item.id != id).toList());
    await _deletePhoto(File(entry.imagePath));
  });

  Future<void> updateNote(String id, String note) =>
      _edit(id, (entry) => entry.copyWith(note: note.trim()));

  Future<void> moveToGarden(String id, String? gardenId) => _edit(
    id,
    (entry) => entry.copyWith(gardenId: gardenId, changeGarden: true),
  );

  Future<void> _edit(String id, HistoryEntry Function(HistoryEntry) change) =>
      _serialize(() async {
        if (byId(id) != null) {
          await _replace([
            for (final item in _entries) item.id == id ? change(item) : item,
          ]);
        }
      });

  HistoryEntry? byId(String id) {
    for (final entry in _entries) {
      if (entry.id == id) return entry;
    }
    return null;
  }

  Future<T> _serialize<T>(Future<T> Function() perform) {
    // In memory, each list replacement is synchronous and photos use separate
    // temporary directories, so there is no shared write to serialize.
    if (_dir == null) return perform();
    final operation = _writing.then((_) => perform());
    _writing = operation.then<void>(
      (_) {},
      onError: (Object e) => debugPrint('HistoryStore: write failed ($e)'),
    );
    return operation;
  }

  Future<void> _replace(List<HistoryEntry> entries) async {
    if (_dir != null) {
      final temp = File('${_indexFile.path}.tmp');
      await temp.writeAsString(
        jsonEncode(entries.map((item) => item.toJson()).toList()),
        flush: true,
      );
      await temp.rename(_indexFile.path);
    }
    _entries = entries;
    notifyListeners();
  }

  Future<void> _deletePhoto(File photo) async {
    try {
      await photo.delete();
    } on FileSystemException catch (e) {
      debugPrint('HistoryStore: photo cleanup failed ($e)');
    }
  }
}
