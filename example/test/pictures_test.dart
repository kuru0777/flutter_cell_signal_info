@Tags(['pictures'])
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';
import 'package:flutter_cell_signal_info_example/src/app.dart';
import 'package:flutter_cell_signal_info_example/src/radio_source.dart';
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

  testWidgets('turn', (tester) async {
    await openApp(tester, DemoSource(start: 40), tab: 2);
    await tester.tap(find.text('Start turning'));
    await run(tester, 14);
    await save(tester, 'turning');
    for (var i = 0; i < 900 && find.text('Stop').evaluate().isNotEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    await run(tester, 1);
    await save(tester, 'turn');
    await closeApp(tester);
  });

  testWidgets('wifi', (tester) async {
    await openApp(tester, DemoSource(), tab: 3);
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
