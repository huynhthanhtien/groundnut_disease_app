import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:groundnut_disease_app/data/disease_info.dart';
import 'package:groundnut_disease_app/screens/disease_detail_screen.dart';

void main() {
  test('every disease has treatment products and none uses Carbendazim', () {
    for (final disease in kDiseases) {
      expect(disease.treatment.products, isNotEmpty, reason: disease.label);
      expect(
        disease.treatment.products.join(' ').toLowerCase(),
        isNot(contains('carbendazim')),
        reason: disease.label,
      );
    }
  });

  testWidgets('every detail screen shows its treatment', (tester) async {
    for (final disease in kDiseases) {
      // A fresh app per disease, so no scroll position carries over.
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(disease.label),
          home: DiseaseDetailScreen(info: disease),
        ),
      );
      for (final text in [
        'Thuốc điều trị',
        disease.treatment.method,
        kTreatmentSource,
      ]) {
        await tester.scrollUntilVisible(
          find.text(text),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pump();
      }
      expect(tester.takeException(), isNull, reason: disease.label);
    }
  });
}
