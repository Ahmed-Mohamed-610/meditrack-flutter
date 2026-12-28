import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meditrack/main.dart';

void main() {
  testWidgets(
      'mobile dashboard remains usable and medicine form saves a fictional entry',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MediTrackApp(demoMode: true));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final saved = find.text('My medicines');
    await tester.scrollUntilVisible(saved, 120);
    await tester.pumpAndSettle();
    await tester.tap(saved);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add medicine'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byType(TextFormField).at(0), 'Fictional test item');
    await tester.enterText(find.byType(TextFormField).at(1), 'Sample only');
    final save = find.text('Save medicine');
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Fictional test item'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'dashboard survives mobile scrolling and repeated viewport resize',
      (tester) async {
    tester.view.physicalSize = const Size(500, 896);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MediTrackApp(demoMode: true));
    await tester.pumpAndSettle();
    for (final width in [500.0, 860.0, 390.0, 500.0]) {
      tester.view.physicalSize = Size(width, 896);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Active medicines'), findsOneWidget);
      expect(find.text('Upcoming visits'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      await tester.drag(find.byType(ListView).first, const Offset(0, -900));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(ListView).first, const Offset(0, 900));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Active medicines'), findsOneWidget);
      expect(find.text('Upcoming visits'), findsOneWidget);
    }
  });
}
