import 'package:flutter/widgets.dart';
import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';
import 'package:flutter_cell_signal_info_example/src/radio_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;

import 'support.dart';

const _bareCell = CellReading(
  technology: CellTechnology.gsm,
  connection: CellConnection.primary,
  level: SignalLevel.poor,
  dbm: -103,
);

void main() {
  setUpAll(loadAppFonts);

  testWidgets('shows the serving cell', (tester) async {
    final semantics = tester.ensureSemantics();
    await openApp(tester, DemoSource());
    expect(find.text('Demo Mobile'), findsOneWidget);
    expect(find.text('4G'), findsOneWidget);
    expect(find.text('Demo data'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('1815'), 200);
    await tester.drag(find.byType(ListView), const Offset(0, 3000));
    await tester.pump();
    expect(find.bySemanticsLabel(RegExp(r'^-\d+ dBm$')), findsWidgets);
    semantics.dispose();
    await closeApp(tester);
  });

  testWidgets('says what the phone does not report', (tester) async {
    await openApp(
      tester,
      FixedSource(info: const CellularInfo(cells: [_bareCell])),
    );
    // RSRP, RSRQ and SINR do not exist on GSM, and seven facts are missing.
    expect(find.text('Not reported'), findsNWidgets(10));
    await tester.scrollUntilVisible(
      find.text('This phone does not report the channel.'),
      200,
    );
    await tester.scrollUntilVisible(find.text('Radio path'), 200);
    expect(find.text('Copy the cell ID'), findsNothing);
    expect(find.text('Demo data'), findsNothing);
    await closeApp(tester);
  });

  testWidgets('lists every cell', (tester) async {
    await openApp(tester, DemoSource(), tab: 1);
    expect(find.text('6 cells'), findsOneWidget);
    expect(find.text('In use'), findsOneWidget);
    expect(find.text('Also in use'), findsOneWidget);
    expect(find.text('NR n78'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('a full turn ends in a result', (tester) async {
    await openApp(tester, DemoSource(), tab: 2);
    expect(find.text('Which way is better?'), findsOneWidget);
    await tester.tap(find.text('Start turning'));
    await tester.pump();
    expect(find.text('Stop'), findsOneWidget);
    for (var i = 0; i < 2000 && find.text('Stop').evaluate().isNotEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    expect(find.text('Turn again'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('a phone without a compass gets no turn', (tester) async {
    await openApp(
      tester,
      FixedSource(
        info: const CellularInfo(cells: [_bareCell]),
        noCompass: true,
      ),
      tab: 2,
    );
    expect(find.text('No compass'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('shows Wi-Fi, and its absence', (tester) async {
    await openApp(tester, DemoSource(), tab: 3);
    expect(find.text('Demo Network'), findsOneWidget);
    expect(find.text('Wi-Fi 6'), findsOneWidget);
    expect(find.text('44'), findsOneWidget);
    await closeApp(tester);
    await openApp(tester, FixedSource(), tab: 3);
    expect(find.text('Not on Wi-Fi'), findsOneWidget);
    await closeApp(tester);
  });

  for (final (code, title) in const [
    (CellSignalException.permissionDenied, 'Cell data sits behind location'),
    (CellSignalException.locationOff, 'Location is off'),
    (CellSignalException.unsupported, 'No cellular radio'),
    (CellSignalException.readFailed, 'The read failed'),
  ]) {
    testWidgets('explains $code and offers the demo', (tester) async {
      await openApp(tester, FixedSource(error: CellSignalException(code, 'x')));
      expect(find.text(title), findsOneWidget);
      await tester.tap(find.text('See it with demo data'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      expect(find.text('Demo Mobile'), findsOneWidget);
      await tester.tap(find.text('Demo data'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      expect(find.text(title), findsOneWidget);
      await closeApp(tester);
    });
  }

  testWidgets('says when there is no service', (tester) async {
    await openApp(tester, FixedSource(info: const CellularInfo()));
    expect(find.text('No service'), findsOneWidget);
    await closeApp(tester);
  });

  // An overflow fails a test by itself, so building each screen is the check.
  for (final locale in const [Locale('en'), Locale('tr')]) {
    for (var tab = 0; tab < 4; tab++) {
      testWidgets('tab $tab fits a small screen and big text in $locale', (
        tester,
      ) async {
        await openApp(
          tester,
          DemoSource(),
          tab: tab,
          locale: locale,
          size: const Size(320, 568),
          textScale: 1.6,
          themeMode: ThemeMode.dark,
        );
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull);
        await closeApp(tester);
      });
    }
  }

  testWidgets('labels and contrast hold up', (tester) async {
    final semantics = tester.ensureSemantics();
    for (final (tab, mode) in [
      for (var tab = 0; tab < 4; tab++) ...[
        (tab, ThemeMode.light),
        (tab, ThemeMode.dark),
      ],
    ]) {
      await openApp(tester, DemoSource(), tab: tab, themeMode: mode);
      await tester.pump(const Duration(seconds: 1));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await closeApp(tester);
    }
    semantics.dispose();
  });
}
