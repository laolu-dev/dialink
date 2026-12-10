import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:toastification/toastification.dart';

import 'package:dialink/src/shared/utils/toasts.dart';

void main() {
  test('short messages stay at least 4 seconds', () {
    expect(Toasts.readingTime('Saved.'), const Duration(seconds: 4));
  });

  test('longer messages get time to read', () {
    // 11 words: 2 + 11 / 3 = 5.67 seconds.
    expect(
      Toasts.readingTime(
        "Account created. We've emailed you a code to confirm your address.",
      ),
      const Duration(milliseconds: 5667),
    );
  });

  test('very long messages stop at 10 seconds', () {
    expect(Toasts.readingTime('word ' * 60), const Duration(seconds: 10));
  });

  // Toastification still builds on the legacy in-framework Material library;
  // its toasts must keep rendering above the app's material_ui MaterialApp.
  testWidgets('a toast still shows above the app', (tester) async {
    await tester.pumpWidget(
      const ToastificationWrapper(
        child: MaterialApp(home: Scaffold(body: SizedBox.expand())),
      ),
    );
    Toasts.error('That time was just booked by someone else.');
    await tester.pumpAndSettle();
    expect(
      find.text('That time was just booked by someone else.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    // Let it close.
    await tester.pump(const Duration(seconds: 11));
    await tester.pumpAndSettle();
  });
}
