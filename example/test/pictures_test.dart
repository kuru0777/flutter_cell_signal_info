@Tags(['pictures'])
library;

import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';
import 'package:flutter_cell_signal_info_example/src/app.dart';
import 'package:flutter_cell_signal_info_example/src/radio_source.dart';
import 'package:flutter_cell_signal_info_example/src/records_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;

import 'support.dart';

/// Draws the README's pictures from the real screens and demo data:
///
///     flutter test --run-skipped -t pictures --update-goldens
void main() {
  setUpAll(loadAppFonts);

  Future<void> save(WidgetTester tester, String name) => expectLater(
    find.byType(CellSignalApp),
    matchesGoldenFile('../../doc/images/$name.png'),
  );

  Future<void> run(WidgetTester tester, int seconds) async {
    for (var i = 0; i < seconds * 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('signal', (tester) async {
    await openApp(tester, DemoSource());
    await run(tester, 25);
    await save(tester, 'signal');
    await closeApp(tester);
  });

  testWidgets('signal, weak and dark, in Turkish', (tester) async {
    await openApp(
      tester,
      DemoSource(start: 60),
      themeMode: ThemeMode.dark,
      locale: const Locale('tr'),
    );
    await run(tester, 24);
    await save(tester, 'signal-weak');
    await tester.drag(find.byType(ListView), const Offset(0, -560));
    await run(tester, 1);
    await save(tester, 'signal-details');
    await closeApp(tester);
  });

  testWidgets('cells', (tester) async {
    await openApp(tester, DemoSource(start: 14), tab: 1);
    await run(tester, 2);
    await save(tester, 'cells');
    await closeApp(tester);
  });

  testWidgets('cells, dark', (tester) async {
    await openApp(
      tester,
      DemoSource(start: 80),
      tab: 1,
      themeMode: ThemeMode.dark,
    );
    await run(tester, 2);
    await save(tester, 'cells-dark');
    await closeApp(tester);
  });

  testWidgets('hunt', (tester) async {
    await openApp(
      tester,
      DemoSource(start: 40),
      tab: 2,
      camera: const CustomPaint(painter: _Street()),
    );
    await tester.tap(find.text('Start turning'));
    await run(tester, 14);
    await save(tester, 'turning');
    for (var i = 0; i < 900 && find.text('Stop').evaluate().isNotEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    await run(tester, 1);
    await save(tester, 'turn');
    await tester.tap(find.text('Camera'));
    await tester.pump();
    await save(tester, 'camera-away');
    final ahead = RegExp(r'^(1[3-8])\u00b0 to the right$');
    for (
      var i = 0;
      i < 900 && find.textContaining(ahead).evaluate().isEmpty;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    await save(tester, 'camera');
    await closeApp(tester);
  });

  testWidgets('tower', (tester) async {
    await openApp(
      tester,
      DemoSource(),
      tab: 2,
      camera: const CustomPaint(painter: _Street()),
    );
    await tester.tap(find.text('Tower'));
    await tester.pump();
    await tester.tap(find.text('Start searching'));
    await run(tester, 45);
    await save(tester, 'tower-early');
    await run(tester, 54);
    await save(tester, 'tower');
    await tester.tap(find.text('Camera'));
    await tester.pump();
    await save(tester, 'tower-camera');
    await closeApp(tester);
  });

  testWidgets('records', (tester) async {
    final folder = Directory.systemTemp.createTempSync('records');
    addTearDown(() => folder.deleteSync(recursive: true));
    // A made-up tower of the test network, in the open sea.
    final source = File('${folder.path}/001.csv')
      ..writeAsStringSync(
        'LTE,1,1,4021,19712,0,0.004,0.006,900,12,1,1700000000,1798000000,0\n'
        'LTE,1,1,4021,19713,0,0.006,0.003,900,12,1,1700000000,1798000000,0\n',
      );
    final records = RecordsModel(
      folder: () async => folder,
      pick: () async => source.path,
    );
    await tester.runAsync(records.choose);
    await openApp(
      tester,
      FixedSource(
        info: const CellularInfo(
          cells: [
            CellReading(
              technology: CellTechnology.lte,
              connection: CellConnection.primary,
              level: SignalLevel.good,
              dbm: -91,
              mcc: '001',
              mnc: '01',
              areaCode: 4021,
              cellId: 19712,
              physicalCellId: 214,
              channel: 1300,
            ),
          ],
        ),
      ),
      tab: 2,
      locale: const Locale('tr'),
      records: records,
    );
    await tester.tap(find.text('Kule'));
    await run(tester, 1);
    await save(tester, 'records');
    await tester.ensureVisible(find.text('Yenile'));
    await tester.pump();
    await tester.tap(find.text('Yenile'));
    await run(tester, 1);
    await save(tester, 'records-sheet');
    await closeApp(tester);
  });

  testWidgets('tower not on record', (tester) async {
    final folder = Directory.systemTemp.createTempSync('records');
    addTearDown(() => folder.deleteSync(recursive: true));
    // Made-up towers of the test network, in the open sea.
    const places = [
      (0.0052, -0.0041),
      (-0.0060, 0.0035),
      (0.0021, 0.0078),
      (-0.0034, -0.0090),
      (0.0110, 0.0062),
    ];
    final source = File('${folder.path}/001.csv')
      ..writeAsStringSync(
        [
          for (final (index, (north, east)) in places.indexed)
            'LTE,1,1,4021,${(index + 1) * 256},0,$east,$north,900,12,1,'
                '1700000000,1798000000,0\n',
        ].join(),
      );
    final records = RecordsModel(
      folder: () async => folder,
      pick: () async => source.path,
    );
    await tester.runAsync(records.choose);
    await openApp(
      tester,
      FixedSource(
        info: const CellularInfo(
          cells: [
            CellReading(
              technology: CellTechnology.lte,
              connection: CellConnection.primary,
              level: SignalLevel.good,
              dbm: -86,
              mcc: '001',
              mnc: '01',
              areaCode: 4021,
              cellId: 19712,
              physicalCellId: 239,
              channel: 1300,
            ),
          ],
        ),
        position: const PhonePosition(0, 0, accuracyMeters: 8),
      ),
      tab: 2,
      locale: const Locale('tr'),
      records: records,
    );
    await tester.tap(find.text('Kule'));
    await run(tester, 1);
    await save(tester, 'tower-missing');
    await tester.tap(find.text('Aramaya başla'));
    await run(tester, 2);
    await save(tester, 'tower-nearby');
    await closeApp(tester);
  });

  testWidgets('places', (tester) async {
    await openApp(tester, DemoSource(start: 10), tab: 2);
    await tester.tap(find.text('Place'));
    await tester.pump();
    for (final name in ['Balcony', 'Kitchen', 'Bedroom']) {
      await tester.tap(find.text('Measure here'));
      await run(tester, 5);
      await tester.tap(find.textContaining('Place ').last);
      await run(tester, 1);
      await tester.enterText(find.byType(EditableText), name);
      await tester.tap(find.text('Save'));
      await run(tester, 9);
    }
    await save(tester, 'places');
    await closeApp(tester);
  });

  testWidgets('analysis', (tester) async {
    await openApp(tester, DemoSource(start: 44), tab: 3);
    await run(tester, 50);
    await save(tester, 'analysis');
    await tester.drag(find.byType(ListView), const Offset(0, -620));
    await run(tester, 1);
    await save(tester, 'analysis-log');
    await closeApp(tester);
  });

  testWidgets('wifi', (tester) async {
    await openApp(tester, DemoSource(), tab: 4);
    await run(tester, 1);
    await save(tester, 'wifi');
    await closeApp(tester);
  });

  testWidgets('permission', (tester) async {
    await openApp(
      tester,
      FixedSource(
        error: const CellSignalException(
          CellSignalException.permissionDenied,
          'no',
        ),
      ),
    );
    await save(tester, 'permission');
    await closeApp(tester);
  });
}

/// Stands in for the camera's picture: roofs against an evening sky.
class _Street extends CustomPainter {
  const _Street();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF8FA9BC),
    );
    for (final (left, top, width, shade) in const [
      (0.0, 0.42, 0.22, 0xFF5E7487),
      (0.2, 0.3, 0.2, 0xFF506678),
      (0.38, 0.48, 0.3, 0xFF62798C),
      (0.62, 0.24, 0.18, 0xFF4B6072),
      (0.78, 0.4, 0.24, 0xFF586E80),
    ]) {
      canvas.drawRect(
        Rect.fromLTWH(
          left * size.width,
          top * size.height,
          width * size.width,
          size.height,
        ),
        Paint()..color = Color(shade),
      );
    }
  }

  @override
  bool shouldRepaint(_Street old) => false;
}
