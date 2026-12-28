import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meditrack/main.dart';

void main() {
  testWidgets(
      'appointments can be searched, filtered, created and reset without live integrations',
      (tester) async {
    tester.view.physicalSize = const Size(1100, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MediTrackApp(demoMode: true));
    await tester.pumpAndSettle();
    final visits = find.text('Appointments');
    await tester.ensureVisible(visits);
    await tester.tap(visits);
    await tester.pumpAndSettle();
    expect(find.textContaining('Fictional session data only'), findsOneWidget);
    expect(find.text('Demo clinic'), findsOneWidget);
    await tester.tap(find.text('Past'));
    await tester.pumpAndSettle();
    expect(find.text('No matching appointments.'), findsOneWidget);
    await tester.tap(find.text('Upcoming'));
    await tester.pumpAndSettle();
    expect(find.text('Demo clinic'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'no match');
    await tester.pumpAndSettle();
    expect(find.text('No matching appointments.'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear appointment search'));
    await tester.pumpAndSettle();
    expect(find.text('Demo clinic'), findsOneWidget);

    await tester.tap(find.text('Add appointment'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byType(TextFormField).first, 'Fictional clinic Z');
    await tester.enterText(find.byType(TextFormField).at(1), 'Example');
    await tester.ensureVisible(find.text('Save appointment'));
    await tester.tap(find.text('Save appointment'));
    await tester.pumpAndSettle();
    expect(find.text('Fictional clinic Z'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Reset fictional demo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Reset fictional demo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset demo'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(visits);
    await tester.tap(visits);
    await tester.pumpAndSettle();
    expect(find.text('Fictional clinic Z'), findsNothing);
    expect(find.text('Demo clinic'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('medical file storage remains unavailable in demo',
      (tester) async {
    tester.view.physicalSize = const Size(1100, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MediTrackApp(demoMode: true));
    await tester.pumpAndSettle();
    final records = find.text('Medical records');
    await tester.ensureVisible(records);
    await tester.tap(records);
    await tester.pumpAndSettle();
    expect(find.text('Private file storage is disabled in Demo Mode.'),
        findsOneWidget);
    expect(find.byIcon(Icons.upload_file), findsNothing);
  });
}
