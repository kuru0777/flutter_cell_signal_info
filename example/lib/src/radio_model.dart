import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';

import 'radio_source.dart';

/// The latest readings, and the short history that the first screen draws.
class RadioModel extends ChangeNotifier {
  RadioModel(this._source);

  static const historyLength = 48;

  RadioSource _source;
  StreamSubscription<CellularInfo>? _cellularSub;
  StreamSubscription<WifiInfo?>? _wifiSub;
  bool _disposed = false;

  RadioSource get source => _source;

  /// The last cellular read, or `null` before the first one.
  CellularInfo? cellular;

  /// Why the last cellular read failed, or `null` if it did not.
  CellSignalException? error;

  WifiInfo? wifi;
  bool wifiRead = false;

  /// Serving cell strengths in dBm, oldest first.
  List<int> get history {
    final samples = log.samples;
    final from = samples.length - historyLength;
    return [
      for (final sample in samples.skip(from < 0 ? 0 : from)) sample.cell.dbm!,
    ];
  }

  /// Every serving cell measurement since the app was opened.
  final SignalLog log = SignalLog();

  bool get isRunning => _cellularSub != null;

  void start() {
    if (isRunning) return;
    _cellularSub = _source.cellular().listen((info) {
      cellular = info;
      error = null;
      log.add(info);
      notifyListeners();
    }, onError: _onCellularError);
    _wifiSub = _source.wifi().listen(
      (info) {
        wifi = info;
        wifiRead = true;
        notifyListeners();
      },
      onError: (Object _) {
        wifi = null;
        wifiRead = true;
        notifyListeners();
      },
    );
  }

  void _onCellularError(Object failure) {
    cellular = null;
    error = failure is CellSignalException
        ? failure
        : CellSignalException(CellSignalException.readFailed, '$failure');
    notifyListeners();
  }

  void stop() {
    unawaited(_cellularSub?.cancel());
    unawaited(_wifiSub?.cancel());
    _cellularSub = null;
    _wifiSub = null;
  }

  /// Swaps the source, for entering and leaving the demo.
  void use(RadioSource source) {
    stop();
    _source = source;
    cellular = null;
    error = null;
    wifi = null;
    wifiRead = false;
    log.clear();
    start();
    notifyListeners();
  }

  void clearLog() {
    log.clear();
    notifyListeners();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    stop();
    super.dispose();
  }
}
