import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dialink/src/app/theme/app_themes.dart';
import 'package:dialink/src/app/theme/theme_builder.dart';
import 'package:dialink/src/core/network/api_exception.dart';
import 'package:dialink/src/core/network/page_response.dart';
import 'package:dialink/src/core/network/result.dart';
import 'package:dialink/src/data/doctors/doctor_repository.dart';
import 'package:dialink/src/data/doctors/models/provider_model.dart';
import 'package:dialink/src/features/booking/views/find_doctor_screen.dart';
import 'package:dialink/src/shared/widgets/initials_avatar.dart';

ProviderModel _doctor(String first, String last, String specialty) =>
    ProviderModel(
      id: '$first$last',
      firstName: first,
      lastName: last,
      specialty: specialty,
      timeZone: 'Africa/Lagos',
    );

final _doctors = [
  _doctor('Tolu', 'Ade', 'General practice'),
  _doctor('Kemi', 'Bello', 'Dermatology'),
  _doctor('Chidi', 'Eze', 'Dermatology'),
];

/// Filters like the API: both optional, case-insensitive, match anywhere.
class _Doctors extends DoctorRepository {
  _Doctors([this.doctors = _initialDoctors]) : super(Dio());

  static const _initialDoctors = <ProviderModel>[];

  /// Searched instead of the three above when not empty.
  final List<ProviderModel> doctors;

  /// When set, a request for a later page fails.
  bool failMore = false;

  final searches = <({String? name, String? specialty})>[];

  @override
  FutureResultOf<List<String>> getSpecialties() async =>
      const Success(['General practice', 'Dermatology', 'Paediatrics']);

  @override
  FutureResultOf<PageResponse<ProviderModel>> searchProviders({
    String? name,
    String? specialty,
    int page = 0,
    int size = 20,
    CancelToken? cancelToken,
  }) async {
    searches.add((name: name, specialty: specialty));
    bool has(String value, String? part) =>
        part == null ||
        part.isEmpty ||
        value.toLowerCase().contains(part.toLowerCase());
    if (page > 0 && failMore) {
      return const Failure(ClientException(message: 'Network down'));
    }
    final all = [
      for (final d in doctors.isEmpty ? _doctors : doctors)
        if (has(d.name, name) && has(d.specialty, specialty)) d,
    ];
    return Success(
      PageResponse(
        items: all.skip(page * size).take(size).toList(),
        page: page,
        size: size,
        totalElements: all.length,
      ),
    );
  }
}

Future<_Doctors> _pump(
  WidgetTester tester, [
  _Doctors? repo,
  double textScale = 1,
]) async {
  final doctors = repo ?? _Doctors();
  await tester.binding.setSurfaceSize(const Size(390, 844));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [doctorRepoProvider.overrideWithValue(doctors)],
      child: MaterialApp(
        theme: buildTheme(AppThemeId.clinical, Brightness.light),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const Scaffold(body: FindDoctorScreen()),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return doctors;
}

void main() {
  testWidgets('a specialty chip filters the list; tapping it again clears', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('Dr. Tolu Ade'), findsOneWidget);

    final row = find.byWidgetPredicate(
      (w) => w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
    );
    final chip = find.descendant(of: row, matching: find.text('Dermatology'));
    // Swipe the row along, as a patient would, to reach the chip.
    await tester.drag(row, const Offset(-200, 0));
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(find.text('Dr. Tolu Ade'), findsNothing);
    expect(find.text('Dr. Kemi Bello'), findsOneWidget);

    // The chosen chip moves to the front, so it's still in view.
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(find.text('Dr. Tolu Ade'), findsOneWidget);
  });

  testWidgets('typing a specialty as a name offers that specialty', (
    tester,
  ) async {
    await _pump(tester);
    await tester.enterText(find.byType(TextField), 'derma');
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();

    expect(find.text('No doctors named "derma"'), findsOneWidget);
    await tester.tap(find.text('Show Dermatology doctors'));
    await tester.pumpAndSettle();

    expect(find.text('Dr. Kemi Bello'), findsOneWidget);
    expect(find.text('Dr. Chidi Eze'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '',
    );
  });

  testWidgets('the filter opens as a bottom sheet and applies its choice', (
    tester,
  ) async {
    await _pump(tester);
    await tester.tap(find.bySemanticsLabel('Filters'));
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsOneWidget);
    await tester.tap(find.widgetWithText(RadioListTile<String>, 'Dermatology'));
    await tester.tap(find.text('Show doctors'));
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Dr. Tolu Ade'), findsNothing);
    expect(find.text('Dr. Kemi Bello'), findsOneWidget);
    expect(find.bySemanticsLabel('Filters, 1 on'), findsOneWidget);
  });

  testWidgets('each doctor card is read as one button', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester);

    expect(
      tester.getSemantics(find.text('Dr. Tolu Ade')),
      matchesSemantics(
        label: "Dr. Tolu Ade\nGeneral practice",
        hint: 'See available times',
        isButton: true,
        hasTapAction: true,
        hasFocusAction: true,
        isFocusable: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('"Show more doctors" adds the next page until all are shown', (
    tester,
  ) async {
    final many = [
      for (var i = 0; i < 45; i++)
        _doctor('Doctor', i.toString().padLeft(2, '0'), 'Paediatrics'),
    ];
    await _pump(tester, _Doctors(many));

    final list = find.byType(Scrollable).last;
    final more = find.text('Show more doctors');
    await tester.scrollUntilVisible(more, 300, scrollable: list);
    expect(find.text('Showing 20 of 45'), findsOneWidget);

    await tester.tap(more);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(more, 300, scrollable: list);
    expect(find.text('Showing 40 of 45'), findsOneWidget);

    await tester.tap(more);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Dr. Doctor 44'),
      300,
      scrollable: list,
    );
    expect(more, findsNothing);
  });

  test('a page that fails to load keeps the list and allows a retry', () async {
    final repo = _Doctors([
      for (var i = 0; i < 25; i++) _doctor('Doctor', '$i', 'Paediatrics'),
    ])..failMore = true;
    final container = ProviderContainer(
      overrides: [doctorRepoProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    final search = searchProvidersProvider();
    final sub = container.listen(search, (_, _) {});
    addTearDown(sub.close);

    await container.read(search.future);
    expect(await container.read(search.notifier).loadMore(), isFalse);
    var state = container.read(search).value!;
    expect(state.items, hasLength(20));
    expect(state.loadingMore, isFalse);
    expect(state.hasMore, isTrue);

    repo.failMore = false;
    expect(await container.read(search.notifier).loadMore(), isTrue);
    state = container.read(search).value!;
    expect(state.items, hasLength(25));
    expect(state.hasMore, isFalse);
  });

  testWidgets('at large text doctor cards drop the avatar for the words', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.byType(InitialsAvatar), findsNWidgets(3));

    await _pump(tester, null, 2);
    expect(tester.takeException(), isNull);
    expect(find.byType(InitialsAvatar), findsNothing);
    expect(find.text('Dr. Tolu Ade'), findsOneWidget);
  });
}
