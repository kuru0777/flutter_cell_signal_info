import 'package:camera/camera.dart' show CameraPreview;
import 'package:flutter/widgets.dart';
import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';
import 'package:flutter_cell_signal_info_example/src/app.dart';
import 'package:flutter_cell_signal_info_example/src/radio_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// Opens the example app on the device and walks through its tabs with whatever
/// the device's own radios report.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the app shows what the plugin reads', (tester) async {
    final access = await FlutterCellSignalInfo.checkAccess();
    await tester.pumpWidget(
      const CellSignalApp(source: LiveSource(), locale: Locale('en')),
    );
    for (
      var i = 0;
      i < 80 && find.text('Listening').evaluate().isNotEmpty;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    if (!access.canReadCells) {
      expect(find.text('Allow'), findsOneWidget);
      return;
    }
    // Once in the big reading, and on LTE and NR once more for RSRP.
    expect(find.text('dBm'), findsWidgets);
    expect(find.text('Demo data'), findsNothing);

    await tester.tap(find.text('Cells'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('In use'), findsOneWidget);

    await tester.tap(find.text('Hunt'));
    await tester.pump(const Duration(seconds: 1));
    if (find.text('No compass').evaluate().isEmpty) {
      expect(find.text('Which way is better?'), findsOneWidget);

      // An emulator has a made-up camera, or none.
      await tester.tap(find.text('Camera'));
      final picture = find.byType(CameraPreview);
      final none = find.text('No camera');
      for (
        var i = 0;
        i < 150 && picture.evaluate().isEmpty && none.evaluate().isEmpty;
        i++
      ) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      // ignore: avoid_print
      print('CAMERA ${picture.evaluate().isNotEmpty ? 'shown' : 'none'}');
      expect(find.text('The camera is off'), findsNothing);
      expect(
        picture.evaluate().isNotEmpty || none.evaluate().isNotEmpty,
        isTrue,
      );
    }

    // An emulator stands still, so the search starts but finds nothing.
    await tester.tap(find.text('Tower'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Start searching'));
    for (
      var i = 0;
      i < 100 && find.text('Start moving').evaluate().isEmpty;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    // ignore: avoid_print
    print(
      'POSITION ${find.text('Start moving').evaluate().isNotEmpty ? 'yes' : 'no'}',
    );
    expect(find.text('No position'), findsNothing);
    await tester.tap(find.text('Stop'));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Analysis'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Over time'), findsOneWidget);

    await tester.tap(find.text('Wi-Fi'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('This network'), findsOneWidget);

    // ignore: avoid_print
    print(
      'SCREEN ${tester.widgetList<Text>(find.byType(Text)).map((t) => t.data)}',
    );
  });
}
