import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'home.dart';
import 'radio_source.dart';
import 'records_model.dart';
import 'share_csv.dart';
import 'theme.dart';
import 'update_model.dart';
import 'widgets/camera_view.dart';

class CellSignalApp extends StatelessWidget {
  const CellSignalApp({
    super.key,
    required this.source,
    this.locale,
    this.themeMode = ThemeMode.system,
    this.initialTab = 0,
    this.camera = const CameraView(),
    this.onExport = shareCsv,
    this.records,
    this.updates,
  });

  final RadioSource source;
  final Locale? locale;
  final ThemeMode themeMode;
  final int initialTab;

  /// The picture behind the camera hunt.
  final Widget camera;

  /// Gets the log as CSV when the person asks for it.
  final ValueChanged<String> onExport;

  /// Stand-ins for the files and the network, in tests.
  final RecordsModel? records;
  final UpdateModel? updates;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Cell Signal Info',
    debugShowCheckedModeBanner: false,
    locale: locale,
    supportedLocales: const [Locale('en'), Locale('tr')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: buildTheme(Brightness.light),
    darkTheme: buildTheme(Brightness.dark),
    themeMode: themeMode,
    home: AnnotatedRegion<SystemUiOverlayStyle>(
      // Every screen opens with a bright field under the status bar.
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Home(
        source: source,
        initialTab: initialTab,
        camera: camera,
        onExport: onExport,
        records: records,
        updates: updates,
      ),
    ),
  );
}
