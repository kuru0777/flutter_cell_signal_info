import 'dart:math' as math;

import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';

/// Where the screens get their readings: the phone, or a made-up demo.
abstract interface class RadioSource {
  bool get isDemo;
  Stream<CellularInfo> cellular();
  Stream<WifiInfo?> wifi();
  Stream<HeadingReading> headings();
}

/// The phone's own radios, through the plugin.
class LiveSource implements RadioSource {
  const LiveSource();

  @override
  bool get isDemo => false;

  @override
  Stream<CellularInfo> cellular() => FlutterCellSignalInfo.watchCellularInfo();

  @override
  Stream<WifiInfo?> wifi() => FlutterCellSignalInfo.watchWifiInfo();

  @override
  Stream<HeadingReading> headings() => FlutterCellSignalInfo.headings;
}

/// A made-up walk through a made-up network, for a device without a SIM and for
/// the pictures in the README. The screens label it as demo data.
class DemoSource implements RadioSource {
  DemoSource({
    this.interval = const Duration(milliseconds: 700),
    this.start = 0,
  });

  /// Time between readings.
  final Duration interval;

  /// The step of the walk to begin at.
  final int start;

  double _heading = 0;

  @override
  bool get isDemo => true;

  @override
  Stream<CellularInfo> cellular() async* {
    for (var step = start; ; step++) {
      yield reading(step);
      await Future<void>.delayed(interval);
    }
  }

  /// The network at one [step] of the walk.
  CellularInfo reading(int step) {
    // A slow walk toward and away from a window, with a little flutter on top,
    // and up to 7 dB from the way the phone faces.
    final walk = 15 * math.sin(step / 19) + 3 * math.sin(step * 1.7);
    final facing = 7 * math.cos((_heading - 120) * math.pi / 180);
    final rsrp = (-89 + walk + facing).round();
    CellReading neighbor(int pci, int channel, int dbm) => CellReading(
      technology: CellTechnology.lte,
      connection: CellConnection.neighbor,
      level: _level(dbm),
      dbm: dbm,
      rsrp: dbm,
      physicalCellId: pci,
      channel: channel,
    );
    // MCC 001 and MNC 01 are reserved for test networks.
    return CellularInfo(
      operatorName: 'Demo Mobile',
      operatorCode: '00101',
      networkType: 'LTE',
      cells: [
        CellReading(
          technology: CellTechnology.lte,
          connection: CellConnection.primary,
          level: _level(rsrp),
          dbm: rsrp,
          rsrp: rsrp,
          rsrq: -10 + (walk / 6).round(),
          sinr: 12 + (walk / 2).roundToDouble(),
          mcc: '001',
          mnc: '01',
          areaCode: 4021,
          cellId: 1234567,
          physicalCellId: 214,
          channel: 1300,
          bandwidthKhz: 20000,
          timingAdvance: 9,
          measuredAt: DateTime.fromMillisecondsSinceEpoch(step * 1000),
        ),
        CellReading(
          technology: CellTechnology.nr,
          connection: CellConnection.secondary,
          level: _level(rsrp - 6),
          dbm: rsrp - 6,
          rsrp: rsrp - 6,
          physicalCellId: 501,
          channel: 636666,
          platformBands: const [78],
        ),
        neighbor(215, 1300, -101 + (2 * math.sin(step / 5)).round()),
        neighbor(88, 6300, -96 + (2 * math.cos(step / 6)).round()),
        neighbor(317, 3050, -108),
        neighbor(42, 300, -117),
      ],
    );
  }

  static SignalLevel _level(int dbm) => switch (dbm) {
    >= -85 => SignalLevel.great,
    >= -95 => SignalLevel.good,
    >= -105 => SignalLevel.moderate,
    >= -115 => SignalLevel.poor,
    _ => SignalLevel.none,
  };

  @override
  Stream<WifiInfo?> wifi() async* {
    for (var step = start; ; step++) {
      final rssi = (-52 + 6 * math.sin(step / 9)).round();
      yield WifiInfo(
        level: rssi >= -55 ? SignalLevel.great : SignalLevel.good,
        ssid: 'Demo Network',
        bssid: '02:00:5e:00:53:01',
        rssi: rssi,
        frequencyMhz: 5220,
        channelWidthMhz: 80,
        security: 'WPA3',
        standard: 6,
        txMbps: 866,
        rxMbps: 780,
      );
      await Future<void>.delayed(interval);
    }
  }

  @override
  Stream<HeadingReading> headings() async* {
    const tick = Duration(milliseconds: 60);
    // One turn in the time that twelve slices of three readings take.
    final perTick =
        360 / (12 * 3.4 * interval.inMilliseconds / tick.inMilliseconds);
    while (true) {
      yield HeadingReading(degrees: _heading, accuracyDegrees: 8);
      await Future<void>.delayed(tick);
      _heading = (_heading + perTick) % 360;
    }
  }
}
