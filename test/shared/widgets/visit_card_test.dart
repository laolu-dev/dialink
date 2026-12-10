import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dialink/src/app/theme/app_themes.dart';
import 'package:dialink/src/app/theme/theme_builder.dart';
import 'package:dialink/src/core/network/result.dart';
import 'package:dialink/src/core/utils/time.dart';
import 'package:dialink/src/data/appointments/models/appointment_model.dart';
import 'package:dialink/src/data/appointments/models/appointment_status.dart';
import 'package:dialink/src/data/doctors/doctor_repository.dart';
import 'package:dialink/src/data/doctors/models/provider_model.dart';
import 'package:dialink/src/shared/widgets/initials_avatar.dart';
import 'package:dialink/src/shared/widgets/visit_card.dart';

const _provider = ProviderModel(
  id: 'p1',
  firstName: 'Oluwaseun',
  lastName: 'Adebayo-Williams',
  specialty: 'Obstetrics and Gynaecology',
  timeZone: 'Africa/Lagos',
);

class _Doctors extends DoctorRepository {
  _Doctors() : super(Dio());

  @override
  FutureResultOf<ProviderModel> getProvider(String id) async =>
      const Success(_provider);
}

Future<void> _pump(WidgetTester tester, double textScale) async {
  final now = DateTime.now().toUtc();
  await tester.binding.setSurfaceSize(const Size(390, 844));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [doctorRepoProvider.overrideWithValue(_Doctors())],
      child: MaterialApp(
        theme: buildTheme(AppThemeId.clinical, Brightness.light),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: VisitCard(
              appointment: AppointmentModel(
                id: 'a1',
                provider: const ProviderSummary(
                  id: 'p1',
                  firstName: 'Oluwaseun',
                  lastName: 'Adebayo-Williams',
                  specialty: 'Obstetrics and Gynaecology',
                ),
                startTime: now.add(const Duration(days: 2)),
                endTime: now.add(const Duration(days: 2, minutes: 30)),
                status: AppointmentStatus.requested,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(AppTime.init);

  testWidgets('buttons sit side by side at normal text', (tester) async {
    await _pump(tester, 1);
    expect(find.byType(InitialsAvatar), findsOneWidget);
    final move = tester.getRect(find.text('Reschedule'));
    final delete = tester.getRect(find.text('Delete'));
    expect(move.center.dy, delete.center.dy);
  });

  testWidgets('at large text the name takes the width and buttons stack', (
    tester,
  ) async {
    await _pump(tester, 2);
    expect(tester.takeException(), isNull);
    expect(find.byType(InitialsAvatar), findsNothing);

    final move = tester.getRect(
      find.widgetWithText(FilledButton, 'Reschedule'),
    );
    final delete = tester.getRect(
      find.widgetWithText(OutlinedButton, 'Delete'),
    );
    expect(delete.top, greaterThan(move.bottom));
    expect(move.width, delete.width);
  });
}
