import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:groundnut_disease_app/models/detection.dart';
import 'package:groundnut_disease_app/screens/history_screen.dart';
import 'package:groundnut_disease_app/screens/result_screen.dart';
import 'package:groundnut_disease_app/services/history_store.dart';
import 'package:groundnut_disease_app/services/garden_store.dart';

final Uint8List _png = img.encodePng(img.Image(width: 100, height: 100));

Detection _det(String name, double conf, Rect box) =>
    Detection(classId: 0, className: name, confidence: conf, box: box);

void main() {
  testWidgets('result lists a second confident disease', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ResultScreen(
          imageBytes: _png,
          imageWidth: 100,
          imageHeight: 100,
          detections: [
            _det(
              'Early and Late leaf spot',
              0.9,
              const Rect.fromLTRB(0, 0, 20, 20),
            ),
            _det('Rust-Leaf', 0.7, const Rect.fromLTRB(50, 50, 70, 70)),
          ],
        ),
      ),
    );

    expect(find.text('Cũng phát hiện trên ảnh'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('saved result note can be edited', (tester) async {
    final entry = await tester.runAsync(
      () => HistoryStore.instance.save(
        imageBytes: _png,
        imageWidth: 100,
        imageHeight: 100,
        detections: [_det('Rust-Leaf', 0.8, const Rect.fromLTRB(0, 0, 20, 20))],
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ResultScreen(
          imageBytes: _png,
          imageWidth: 100,
          imageHeight: 100,
          detections: entry!.detections,
          savedEntry: entry,
        ),
      ),
    );

    // The note row sits below the diagnosis; scroll it into view.
    await tester.scrollUntilVisible(
      find.text('Chưa có ghi chú'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Thêm'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Ruộng sau nhà');
    await tester.tap(find.widgetWithText(FilledButton, 'Lưu'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Ruộng sau nhà'), findsOneWidget);
    expect(HistoryStore.instance.byId(entry.id)!.note, 'Ruộng sau nhà');
    await tester.runAsync(() => HistoryStore.instance.delete(entry.id));
  });

  testWidgets('history search ignores diacritics and matches disease names', (
    tester,
  ) async {
    final store = HistoryStore.instance;
    final a = await tester.runAsync(
      () => store.save(
        imageBytes: _png,
        imageWidth: 100,
        imageHeight: 100,
        detections: [_det('Rust-Leaf', 0.8, const Rect.fromLTRB(0, 0, 20, 20))],
        note: 'Ruộng sau nhà',
      ),
    );
    final b = await tester.runAsync(
      () => store.save(
        imageBytes: _png,
        imageWidth: 100,
        imageHeight: 100,
        detections: const [],
        note: 'Bãi bồi',
      ),
    );

    await tester.pumpWidget(const MaterialApp(home: HistoryScreen()));
    expect(find.textContaining('Ruộng sau nhà'), findsOneWidget);
    expect(find.textContaining('Bãi bồi'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'ruong');
    await tester.pump();
    expect(find.textContaining('Ruộng sau nhà'), findsOneWidget);
    expect(find.textContaining('Bãi bồi'), findsNothing);

    await tester.enterText(find.byType(TextField), 'gi sat');
    await tester.pump();
    expect(find.textContaining('Ruộng sau nhà'), findsOneWidget);
    expect(find.textContaining('Bãi bồi'), findsNothing);

    await tester.enterText(find.byType(TextField), 'khong co');
    await tester.pump();
    expect(find.textContaining('Không tìm thấy'), findsOneWidget);

    await tester.runAsync(() async {
      await store.delete(a!.id);
      await store.delete(b!.id);
    });
  });

  testWidgets('two scans in the selected garden can be compared', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 820);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(const MaterialApp(home: HistoryScreen()));
    await tester.tap(find.text('Tạo vườn mới'));
    await tester.pumpAndSettle();
    final form = find.byType(TextFormField);
    await tester.enterText(form.at(0), 'Ruộng đậu phộng Tây Sơn');
    await tester.enterText(form.at(1), '500');
    await tester.enterText(form.at(2), 'L14');
    await tester.enterText(form.at(3), 'Tây Sơn');
    await tester.tap(find.text('Lưu hồ sơ'));
    await tester.pumpAndSettle();

    final garden = GardenStore.instance.activeGarden!;
    expect(garden.area, 500);
    expect(garden.name, 'Ruộng đậu phộng Tây Sơn');
    final store = HistoryStore.instance;
    final saved = await tester.runAsync(
      () async => [
        for (final note in ['Buổi sáng', 'Buổi chiều'])
          await store.save(
            imageBytes: _png,
            imageWidth: 100,
            imageHeight: 100,
            detections: const [],
            note: note,
            gardenId: garden.id,
          ),
      ],
    );
    await tester.pump();
    await tester.tap(find.text('So sánh'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('So sánh ảnh (2/2)'));
    await tester.pumpAndSettle();

    expect(find.text('So sánh hai lần quét'), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsNWidgets(2));
    expect(tester.takeException(), isNull);
    await tester.runAsync(() async {
      for (final entry in saved!) {
        await store.delete(entry.id);
      }
    });
  });
}
