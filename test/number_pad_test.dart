import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku_samurai/widgets/number_pad.dart';

void main() {
  testWidgets(
    'shows a raised number preview while pressed and selects on tap',
    (tester) async {
      final selectedNumbers = <int>[];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: NumberPad(onNumberSelected: selectedNumbers.add),
            ),
          ),
        ),
      );

      expect(find.text('5'), findsOneWidget);

      final keyPosition = tester.getCenter(find.text('5'));
      final gesture = await tester.startGesture(keyPosition);
      await tester.pump();

      expect(find.text('5'), findsNWidgets(2));
      await gesture.up();
      await tester.pump();

      expect(selectedNumbers, [5]);
      expect(find.text('5'), findsOneWidget);
    },
  );
}
