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

    await tester.tap(find.text('Turn'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Which way is better?'), findsOneWidget);

    await tester.tap(find.text('Wi-Fi'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('This network'), findsOneWidget);

    // ignore: avoid_print
    print(
      'SCREEN ${tester.widgetList<Text>(find.byType(Text)).map((t) => t.data)}',
    );
  });
}
