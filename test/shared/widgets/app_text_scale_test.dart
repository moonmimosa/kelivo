import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:Kelivo/shared/widgets/app_text_scale.dart';

void main() {
  testWidgets('app font scale multiplies the platform text scale', (
    tester,
  ) async {
    var observedScale = 0.0;

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.2)),
          child: AppTextScale(
            scale: 1.25,
            child: Builder(
              builder: (context) {
                observedScale = MediaQuery.textScalerOf(context).scale(1);
                return const Text('Scaled text');
              },
            ),
          ),
        ),
      ),
    );

    expect(observedScale, closeTo(1.5, 0.001));
  });
}
