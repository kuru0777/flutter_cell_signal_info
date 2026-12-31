import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';
import 'package:flutter_cell_signal_info_example/src/app.dart';
import 'package:flutter_cell_signal_info_example/src/radio_source.dart';
import 'package:flutter_cell_signal_info_example/src/records_model.dart';
import 'package:flutter_cell_signal_info_example/src/update_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;

/// A source that says exactly what a test tells it to.
class FixedSource implements RadioSource {
  FixedSource({
    this.info,
    this.error,
    this.wifiInfo,
    this.noCompass = false,
    this.position,
  });

  final CellularInfo? info;
  final CellSignalException? error;
  final WifiInfo? wifiInfo;
  final bool noCompass;
  final PhonePosition? position;

  @override
  bool get isDemo => false;

  @override
  Stream<CellularInfo> cellular() => error != null
      ? Stream.error(error!)
      : info != null
      ? Stream.value(info!)
      : const Stream.empty();

  @override
  Stream<WifiInfo?> wifi() => Stream.value(wifiInfo);

  @override
  Stream<PhonePosition> positions() => position == null
      ? Stream.error(const PositionRefused())
      : Stream.value(position!);

  @override
  Stream<HeadingReading> headings() => noCompass
      ? Stream.error(
          const CellSignalException(CellSignalException.unsupported, 'none'),
        )
      : Stream.value(const HeadingReading(degrees: 0));
}

/// A source whose reads a test sends one by one.
class StreamSource extends FixedSource {
  StreamSource(this.reads);

  final Stream<CellularInfo> reads;

  @override
  Stream<CellularInfo> cellular() => reads;
}

/// Tests draw text as boxes unless the fonts are loaded by hand.
Future<void> loadAppFonts() async {
  const fonts = {
    'Archivo': ['Archivo-Medium', 'Archivo-Bold'],
    'Archivo Expanded': ['ArchivoExpanded-Bold', 'ArchivoExpanded-Black'],
    'Phosphor Bold': ['Phosphor-Bold'],
    'Phosphor Fill': ['Phosphor-Fill'],
  };
  for (final MapEntry(:key, :value) in fonts.entries) {
    final loader = FontLoader(key);
    for (final file in value) {
      loader.addFont(
        File('fonts/$file.ttf')
            .readAsBytes()
            .then((bytes) => ByteData.sublistView(bytes)),
      );
    }
    await loader.load();
  }
}

/// A folder of its own for a model that keeps files.
Future<Directory> emptyFolder() async {
  final folder = Directory.systemTemp.createTempSync('cell_signal_test');
  addTearDown(() => folder.deleteSync(recursive: true));
  return folder;
}

/// Puts the app on a phone-sized screen.
Future<void> openApp(
  WidgetTester tester,
  RadioSource source, {
  int tab = 0,
  Locale locale = const Locale('en'),
  ThemeMode themeMode = ThemeMode.light,
  Size size = const Size(400, 860),
  double textScale = 1,
  Widget camera = const ColoredBox(color: Color(0xFF55606B)),
  ValueChanged<String>? onExport,
  RecordsModel? records,
  UpdateModel? updates,
}) async {
  tester.view.devicePixelRatio = 2.5;
  tester.view.physicalSize = size * 2.5;
  // The status bar and the gesture bar.
  tester.view.padding = const FakeViewPadding(top: 36 * 2.5, bottom: 16 * 2.5);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(
    CellSignalApp(
      source: source,
      locale: locale,
      themeMode: themeMode,
      initialTab: tab,
      camera: camera,
      onExport: onExport ?? (_) {},
      records: records ?? RecordsModel(folder: emptyFolder),
      updates:
          updates ?? UpdateModel(fetch: () async => '[]', folder: emptyFolder),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 20));
}

/// Takes the app down and lets the demo's last timers run out.
Future<void> closeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 2));
}
