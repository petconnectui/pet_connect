import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pet_connect/core/widgets/motion.dart';
import 'package:pet_connect/core/widgets/primary_button.dart';

void main() {
  double scaleOf(WidgetTester t) => t.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;

  testWidgets('A button shrinks under the finger, springs back and still works', (t) async {
    var taps = 0;
    await t.pumpWidget(MaterialApp(home: Scaffold(body: PrimaryButton(label: 'Book', onPressed: () => taps++))));

    final finger = await t.startGesture(t.getCenter(find.text('Book')));
    await t.pump();
    expect(scaleOf(t), lessThan(1));

    await finger.up();
    await t.pumpAndSettle();
    expect(scaleOf(t), 1);
    expect(taps, 1);
  });

  testWidgets('A loading button does not move', (t) async {
    await t
        .pumpWidget(MaterialApp(home: Scaffold(body: PrimaryButton(label: 'Book', onPressed: () {}, loading: true))));
    await t.startGesture(t.getCenter(find.byType(PrimaryButton)));
    await t.pump();
    expect(scaleOf(t), 1);
  });

  testWidgets('Content is shown at once when the phone reduces motion', (t) async {
    Widget page({required bool still}) => MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: still),
            child: PopIn(key: ValueKey(still), child: const Text('Hello')),
          ),
        );
    double opacity() =>
        t.widget<Opacity>(find.ancestor(of: find.text('Hello'), matching: find.byType(Opacity))).opacity;

    await t.pumpWidget(page(still: false));
    expect(opacity(), 0);
    await t.pumpAndSettle();
    expect(opacity(), 1);

    await t.pumpWidget(page(still: true));
    expect(opacity(), 1);
  });
}
