// A real Flutter engine rendering of the existing demo application. For an
// optional reproducible image, set MEDI_FONT_DIR to the SDK's material_fonts
// and MEDI_CAPTURE_OUT to the absolute output PNG path; run this test directly.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meditrack/main.dart';

void main() {
  testWidgets('render portfolio dashboard from actual Flutter widget tree',
      (tester) async {
    final directory = Platform.environment['MEDI_FONT_DIR']!;
    final output = Platform.environment['MEDI_CAPTURE_OUT']!;
    await tester.runAsync(() async {
      final regular = FontLoader('Roboto');
      for (final name in [
        'Roboto-Regular.ttf',
        'Roboto-Medium.ttf',
        'Roboto-Bold.ttf'
      ]) {
        regular.addFont(File('$directory/$name')
            .readAsBytes()
            .then((b) => ByteData.sublistView(b)));
      }
      await regular.load();
      final icons = FontLoader('MaterialIcons')
        ..addFont(File('$directory/MaterialIcons-Regular.otf')
            .readAsBytes()
            .then((b) => ByteData.sublistView(b)));
      await icons.load();
    });
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const key = ValueKey('portfolio-demo-render');
    await tester.pumpWidget(
        const RepaintBoundary(key: key, child: MediTrackApp(demoMode: true)));
    await tester.pumpAndSettle();
    expect(find.text('Your care dashboard'), findsOneWidget);
    expect(find.text('My medicines'), findsOneWidget);
    expect(find.textContaining('DEMO MODE'), findsOneWidget);
    final boundary =
        tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 1);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      await File(output).writeAsBytes(data!.buffer.asUint8List());
      image.dispose();
    });
  });
}
