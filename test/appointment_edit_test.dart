import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meditrack/models/appointment.dart';
import 'package:meditrack/screens/appointments_screen.dart';
import 'package:meditrack/services/care_repository.dart';
import 'package:meditrack/services/demo_care_repository.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

void main() {
  testWidgets(
      'editing a past fictional appointment preserves date while normalizing saved time',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final now = DateTime.now();
    final past = DateTime(now.year, now.month, now.day - 3);
    final repo = DemoCareRepository(today: now);
    addTearDown(repo.dispose);
    await repo.saveAppointment(Appointment(
        id: 'past-sample',
        doctor: 'Fictional history',
        specialty: 'Sample',
        date: past,
        time: '2:30 PM'));
    await tester.pumpWidget(Provider<CareRepository>.value(
        value: repo,
        child: const MaterialApp(home: AppointmentsScreen(demoMode: true))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Past'));
    await tester.pumpAndSettle();
    expect(find.text('Fictional history'), findsOneWidget);
    await tester.tap(find.byTooltip('Appointment actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byType(TextFormField).first, 'Edited fictional history');
    final save = find.text('Update appointment');
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Edited fictional history'), findsOneWidget);
    expect(
        find.textContaining(DateFormat.yMMMd().format(past)), findsOneWidget);
    expect(find.textContaining('14:30 · Past'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
