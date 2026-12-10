import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dialink/src/app/theme/app_themes.dart';
import 'package:dialink/src/app/theme/theme_builder.dart';
import 'package:dialink/src/shared/widgets/buttons.dart';
import 'package:dialink/src/shared/widgets/skeleton.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget button) => tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(AppThemeId.clinical, Brightness.light),
      home: Scaffold(body: Center(child: button)),
    ),
  );

  testWidgets('loading shimmers the label instead of a spinner', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pump(
      tester,
      PrimaryButton(label: "Save", loading: true, onPressed: () {}),
    );

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(Shimmer), findsOneWidget);
    // The button keeps its size: the label is still laid out.
    expect(find.text("Save"), findsOneWidget);
    expect(find.bySemanticsLabel("Save in progress"), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a loading button ignores taps', (tester) async {
    var taps = 0;
    await pump(
      tester,
      PrimaryButton(label: "Save", loading: true, onPressed: () => taps++),
    );
    await tester.tap(find.byType(FilledButton));
    expect(taps, 0);
  });

  test('a disabled button keeps a readable label', () {
    final theme = buildTheme(AppThemeId.midnight, Brightness.dark);
    final style = theme.filledButtonTheme.style!;
    const disabled = {WidgetState.disabled};
    final background = Color.alphaBlend(
      style.backgroundColor!.resolve(disabled)!,
      theme.scaffoldBackgroundColor,
    );
    final foreground = style.foregroundColor!.resolve(disabled)!;
    expect(_contrast(foreground, background), greaterThan(4.5));
  });
}

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final (hi, lo) = la > lb ? (la, lb) : (lb, la);
  return (hi + .05) / (lo + .05);
}
