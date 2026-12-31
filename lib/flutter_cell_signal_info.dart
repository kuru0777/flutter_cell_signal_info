/// Reads the cellular and Wi-Fi radio measurements that Android gives to apps.
///
/// Every number in this library comes from a platform API, or is computed from
/// one with a published formula. A value that the phone does not report is
/// `null`; nothing is estimated, defaulted or simulated in its place.
///
/// Start with [FlutterCellSignalInfo].
library;

import 'src/flutter_cell_signal_info.dart' show FlutterCellSignalInfo;

export 'src/cell_reading.dart';
export 'src/cell_signal_exception.dart';
export 'src/cellular_info.dart';
export 'src/flutter_cell_signal_info.dart';
export 'src/heading_reading.dart';
export 'src/radio_access.dart';
export 'src/signal_finding.dart';
export 'src/signal_log.dart';
export 'src/tower_search.dart';
export 'src/turn_survey.dart';
export 'src/wifi_info.dart';
