import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';
import 'package:flutter_cell_signal_info_example/src/radio_source.dart';
import 'package:flutter_cell_signal_info_example/src/widgets/scope.dart';
import 'package:flutter_cell_signal_info_example/src/widgets/tower_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show TextField, ThemeMode;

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
    // RSRP, RSRQ and SINR do not exist on GSM, and eight facts are missing.
    expect(find.text('Not reported'), findsNWidgets(11));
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

  /// Lets the demo run until [done], and fails if that never comes.
  Future<void> runUntil(WidgetTester tester, bool Function() done) async {
    for (var i = 0; i < 2000 && !done(); i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    expect(done(), isTrue);
  }

  /// Runs an animation out. The demo never rests, so pumpAndSettle can't.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> tapInView(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await settle(tester);
  }

  testWidgets('a full turn ends in a result, also for the camera', (
    tester,
  ) async {
    await openApp(tester, DemoSource(), tab: 2);
    expect(find.text('Which way is better?'), findsOneWidget);
    await tapInView(tester, find.text('Start turning'));
    expect(find.text('Stop'), findsOneWidget);
    expect(find.textContaining('of 24 measurements'), findsOneWidget);
    await runUntil(tester, () => find.text('Stop').evaluate().isEmpty);
    expect(find.text('Turn again'), findsOneWidget);
    // The demo is up to 14 dB stronger on one side.
    expect(find.textContaining('Face '), findsOneWidget);

    // The camera shows the same turn, and says how far it is to the best way.
    await tapInView(tester, find.text('Camera'));
    expect(find.byType(Scope), findsOneWidget);
    await runUntil(
      tester,
      () => find.textContaining('to the right').evaluate().isNotEmpty,
    );
    await runUntil(
      tester,
      () => find.text('Right in front of you').evaluate().isNotEmpty,
    );
    await closeApp(tester);
  });

  testWidgets('stops a turn when the phone changes cells', (tester) async {
    final reads = StreamController<CellularInfo>();
    await openApp(tester, StreamSource(reads.stream), tab: 2);
    Future<void> read(int second, int pci) async {
      reads.add(
        CellularInfo(
          cells: [
            CellReading(
              technology: CellTechnology.lte,
              connection: CellConnection.primary,
              level: SignalLevel.good,
              dbm: -90,
              channel: 1300,
              physicalCellId: pci,
              measuredAt: DateTime(2026).add(Duration(seconds: second)),
            ),
          ],
        ),
      );
      await tester.pump();
      await tester.pump();
    }

    await read(1, 1);
    await tapInView(tester, find.text('Start turning'));
    await read(2, 1);
    expect(find.text('Stop'), findsOneWidget);
    await read(3, 2);
    expect(find.text('The phone changed cells'), findsOneWidget);
    expect(find.text('Turn again'), findsOneWidget);
    await closeApp(tester);
    unawaited(reads.close());
  });

  testWidgets('the compass goes on after a change of source', (tester) async {
    await openApp(tester, DemoSource(), tab: 2);
    // The way out of this demo leads into a new one.
    await tapInView(tester, find.text('Demo data'));
    await settle(tester);
    expect(find.text('Demo data'), findsOneWidget);
    await tapInView(tester, find.text('Start turning'));
    await runUntil(
      tester,
      () => find.textContaining('5 of 24').evaluate().isNotEmpty,
    );
    await closeApp(tester);
  });

  testWidgets('a walk closes in on the tower, and the camera shows it', (
    tester,
  ) async {
    await openApp(tester, DemoSource(), tab: 2);
    await tapInView(tester, find.text('Tower'));
    expect(find.text('Where is the tower?'), findsOneWidget);
    await tapInView(tester, find.text('Start searching'));
    expect(find.text('Start moving'), findsOneWidget);
    await runUntil(
      tester,
      () => find.textContaining('An even chance').evaluate().isNotEmpty,
    );
    // The walk takes some 100 seconds.
    for (var i = 0; i < 1500; i++) {
      await tester.pump(const Duration(milliseconds: 70));
    }
    final map = tester.widget<TowerMap>(find.byType(TowerMap));
    // The demo's tower stands 420 m east and 510 m north of zero degrees.
    final off = map.estimate!.distanceFrom(510 / 111320, 420 / 111320);
    expect(off, lessThan(map.estimate!.radiusMeters));
    expect(off, lessThan(150));

    await tapInView(tester, find.text('Camera'));
    expect(
      find.textContaining('Tower ~'),
      map.estimate!.halfRadiusMeters <
              map.estimate!.distanceFrom(
                map.position!.latitude,
                map.position!.longitude,
              )
          ? findsOneWidget
          : findsNothing,
    );
    await tapInView(tester, find.text('Tower'));
    await tapInView(tester, find.text('Stop'));
    expect(find.text('Go on searching'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('says why there is no position', (tester) async {
    await openApp(
      tester,
      FixedSource(info: const CellularInfo(cells: [_bareCell])),
      tab: 2,
    );
    await tapInView(tester, find.text('Tower'));
    await tapInView(tester, find.text('Start searching'));
    expect(find.text('No position'), findsOneWidget);
    expect(find.text('Start searching'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('compares places', (tester) async {
    await openApp(tester, DemoSource(), tab: 2);
    await tapInView(tester, find.text('Place'));
    for (final name in ['Place 1', 'Place 2']) {
      await tapInView(tester, find.text('Measure here'));
      expect(find.textContaining('Stay here'), findsOneWidget);
      await runUntil(
        tester,
        () => find.text(name, skipOffstage: false).evaluate().isNotEmpty,
      );
      await tester.pump(const Duration(seconds: 6));
    }
    expect(find.text('Best so far', skipOffstage: false), findsOneWidget);
    expect(
      find.textContaining('weaker than the best', skipOffstage: false),
      findsOneWidget,
    );

    await tapInView(tester, find.text('Place 2', skipOffstage: false));
    await tester.enterText(find.byType(TextField), 'Balcony');
    await tester.tap(find.text('Save'));
    await settle(tester);
    await settle(tester);
    expect(find.text('Balcony', skipOffstage: false), findsOneWidget);

    await tapInView(tester, find.byTooltip('Delete Balcony'));
    expect(find.text('Balcony', skipOffstage: false), findsNothing);
    expect(find.text('Place 1', skipOffstage: false), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('a cell opens, and can be hunted', (tester) async {
    await openApp(tester, DemoSource(), tab: 1);
    await tester.tap(find.text('LTE B20'));
    await settle(tester);
    expect(find.text('6300', skipOffstage: false), findsOneWidget);
    await tapInView(tester, find.text('Hunt this cell'));
    await settle(tester);
    expect(find.text('LTE B20 PCI 88'), findsOneWidget);
    expect(find.text('Hunting'), findsOneWidget);

    await tester.tap(find.text('LTE B20 PCI 88'));
    await settle(tester);
    await tapInView(tester, find.text('The cell in use'));
    await settle(tester);
    expect(find.text('LTE B3 PCI 214'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('explains what is wrong and hands over the log', (tester) async {
    String? csv;
    await openApp(
      tester,
      FixedSource(
        info: const CellularInfo(isRoaming: true, cells: [_bareCell]),
      ),
      tab: 3,
      onExport: (value) => csv = value,
    );
    expect(find.text('The signal arrives weakly'), findsOneWidget);
    expect(find.text('On an old network'), findsOneWidget);
    expect(find.text('Roaming'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Share as CSV'), 200);
    await tapInView(tester, find.text('Share as CSV'));
    expect(csv!.trim().split('\n'), hasLength(2));
    expect(csv, contains('GSM'));
    await tapInView(tester, find.text('Start over'));
    expect(find.text('Share as CSV'), findsNothing);
    await closeApp(tester);
  });

  testWidgets('has nothing to say about a good signal', (tester) async {
    await openApp(tester, DemoSource(start: 20), tab: 3);
    expect(find.text('Nothing is in the way'), findsOneWidget);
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
    await openApp(tester, DemoSource(), tab: 4);
    expect(find.text('Demo Network'), findsOneWidget);
    expect(find.text('Wi-Fi 6'), findsOneWidget);
    expect(find.text('44'), findsOneWidget);
    await closeApp(tester);
    await openApp(tester, FixedSource(), tab: 4);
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
    for (var tab = 0; tab < 5; tab++) {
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

  for (final mode in const ['Kamera', 'Yer', 'Kule']) {
    testWidgets('$mode fits a small screen and big text', (tester) async {
      await openApp(
        tester,
        DemoSource(),
        tab: 2,
        locale: const Locale('tr'),
        size: const Size(320, 568),
        textScale: 1.6,
      );
      await tapInView(tester, find.text(mode));
      if (mode == 'Yer') {
        await tapInView(tester, find.text('Burayı ölç'));
        await tester.pump(const Duration(seconds: 5));
      }
      if (mode == 'Kule') {
        await tapInView(tester, find.text('Aramaya başla'));
        for (var i = 0; i < 600; i++) {
          await tester.pump(const Duration(milliseconds: 70));
        }
      }
      expect(tester.takeException(), isNull);
      await closeApp(tester);
    });
  }

  testWidgets('labels and contrast hold up', (tester) async {
    final semantics = tester.ensureSemantics();
    for (final (tab, mode) in [
      for (var tab = 0; tab < 5; tab++) ...[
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
