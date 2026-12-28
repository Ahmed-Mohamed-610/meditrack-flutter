import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meditrack/main.dart';

void main() {
  testWidgets(
    'demo dashboard navigates to the personal and external lists independently',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const MediTrackApp(demoMode: true));
      await tester.pumpAndSettle();
      expect(find.text('Your care dashboard'), findsOneWidget);
      expect(find.textContaining('DEMO MODE'), findsOneWidget);
      final saved = find.text('My medicines');
      await tester.ensureVisible(saved);
      await tester.pumpAndSettle();
      await tester.tap(saved);
      await tester.pumpAndSettle();
      expect(find.text('Demo medicine A'), findsOneWidget);
      expect(find.text('Demo medicine B'), findsOneWidget);
      await tester.enterText(
        find.byType(TextField),
        'medicine B',
      );
      await tester.pumpAndSettle();
      expect(find.text('Demo medicine A'), findsNothing);
      expect(find.text('Demo medicine B'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      final labelFinder = find.text('Drug label finder');
      await tester.ensureVisible(labelFinder);
      await tester.pumpAndSettle();
      await tester.tap(labelFinder);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'demo');
      await tester.tap(find.text('Search labels'));
      await tester.pumpAndSettle();
      expect(find.text('Demo label A'), findsOneWidget);
      expect(find.text('Demo medicine B'), findsNothing);
    },
  );
}
