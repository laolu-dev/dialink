import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dialink/src/app/theme/app_themes.dart';
import 'package:dialink/src/app/theme/theme_builder.dart';
import 'package:dialink/src/core/storage/preferences.dart';
import 'package:dialink/src/features/onboarding/controllers/onboarding_controller.dart';
import 'package:dialink/src/features/onboarding/views/onboarding_screen.dart';
import 'package:dialink/src/features/onboarding/widgets/onboarding_illustrations.dart';

void main() {
  for (final theme in AppThemeId.values) {
    for (final brightness in Brightness.values) {
      test(
        '${theme.name} ${brightness.name} illustrations are valid SVG',
        () async {
          for (final svg in OnboardingIllustrations.all(
            theme.palette(brightness),
          )) {
            final loader = SvgStringLoader(svg);
            await expectLater(loader.loadBytes(null), completes);
          }
        },
      );
    }
  }

  testWidgets('steps through the pages and remembers it was seen', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [preferencesProvider.overrideWithValue(preferences)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: buildTheme(AppThemeId.clinical, Brightness.light),
          home: const OnboardingScreen(),
        ),
      ),
    );

    expect(find.text("Find the right doctor"), findsOneWidget);
    await tester.tap(find.text("Next"));
    await tester.pumpAndSettle();
    expect(find.text("Book in a few taps"), findsOneWidget);
    await tester.tap(find.text("Next"));
    await tester.pumpAndSettle();
    expect(find.text("Stay on top of your visits"), findsOneWidget);

    expect(container.read(onboardingSeenProvider), isFalse);
    await tester.tap(find.text("Get started"));
    expect(container.read(onboardingSeenProvider), isTrue);
    expect(preferences.getBool('dialink.onboardingSeen'), isTrue);
  });

  Future<void> pumpAt(WidgetTester tester, Size size, double textScale) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [preferencesProvider.overrideWithValue(preferences)],
        child: MaterialApp(
          theme: buildTheme(AppThemeId.clinical, Brightness.light),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: const OnboardingScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the illustration shrinks as text grows, then gives way', (
    tester,
  ) async {
    double artHeight() => tester.getSize(find.byType(SvgPicture)).height;

    await pumpAt(tester, const Size(390, 844), 1);
    final normal = artHeight();

    await pumpAt(tester, const Size(390, 844), 1.5);
    expect(artHeight(), lessThan(normal));

    // A small phone at double text: no room left for it.
    await pumpAt(tester, const Size(320, 568), 2);
    expect(find.byType(SvgPicture), findsNothing);
    expect(find.text("Find the right doctor"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('on a small phone at large text the page scrolls to the end', (
    tester,
  ) async {
    await pumpAt(tester, const Size(320, 568), 2);
    expect(tester.takeException(), isNull);

    final body = find.textContaining("Search by name or specialty");
    final scrollable = find.descendant(
      of: find.byType(PageView),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(body, 100, scrollable: scrollable.last);
    expect(tester.getRect(body).bottom, lessThanOrEqualTo(568));
  });
}
