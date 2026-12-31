import 'dart:convert';
import 'dart:math' as math;

import 'cell_reading.dart';
import 'cellular_info.dart';

/// One measurement of the serving cell, kept by a [SignalLog].
class SignalSample {
  /// Creates a sample.
  const SignalSample({required this.at, required this.cell});

  /// When it was measured, or read if the phone does not say.
  final DateTime at;

  /// The cell in use at that moment.
  final CellReading cell;
}

/// What a stretch of a [SignalLog] adds up to.
class SignalSummary {
  const SignalSummary._({
    required this.count,
    required this.lowest,
    required this.highest,
    required this.mean,
    required this.deviation,
    required this.cellChanges,
    required this.span,
  });

  /// How many measurements it covers.
  final int count;

  /// The weakest of them, in dBm.
  final int lowest;

  /// The strongest of them, in dBm.
  final int highest;

  /// Their mean, in dBm.
  final double mean;

  /// Their standard deviation in dB: how much the signal moves around.
  final double deviation;

  /// How often the phone moved to another cell.
  final int cellChanges;

  /// Time from the first measurement to the last.
  final Duration span;
}

/// The part that one cell has in a [SignalLog].
class CellShare {
  const CellShare._(this.cell, this.count, this.share, this.mean);

  /// The last reading of the cell.
  final CellReading cell;

  /// How many measurements were taken on it.
  final int count;

  /// [count] as a part of the whole log, 0 to 1.
  final double share;

  /// Its mean strength in dBm.
  final double mean;
}

/// Remembers the serving cell's measurements, sums them up and exports them.
///
/// ```dart
/// final log = SignalLog();
/// FlutterCellSignalInfo.watchCellularInfo().listen(log.add);
/// // ... later
/// print(log.summary()?.mean);
/// print(log.toCsv());
/// ```
///
/// Everything stays in memory. An export holds cell identities, which tell
/// roughly where the phone was, so treat it as location data.
class SignalLog {
  /// Creates an empty log that keeps the last [capacity] measurements.
  SignalLog({this.capacity = 7200}) : assert(capacity > 0);

  /// How many measurements are kept. The oldest one makes room for a new one.
  final int capacity;

  final List<SignalSample> _samples = [];

  /// The measurements, oldest first.
  List<SignalSample> get samples => List.unmodifiable(_samples);

  /// Whether nothing was measured yet.
  bool get isEmpty => _samples.isEmpty;

  /// Adds the serving cell of a read and returns whether it counted.
  ///
  /// It does not when there is no service or no strength, or when Android
  /// repeats its last measurement.
  bool add(CellularInfo info) {
    final cell = info.servingCell;
    if (cell == null || cell.dbm == null) return false;
    final last = _samples.lastOrNull?.cell;
    if (last?.measuredAt != null && last!.measuredAt == cell.measuredAt) {
      return false;
    }
    _samples.add(
      SignalSample(at: cell.measuredAt ?? DateTime.now(), cell: cell),
    );
    if (_samples.length > capacity) _samples.removeAt(0);
    return true;
  }

  /// Forgets everything.
  void clear() => _samples.clear();

  List<SignalSample> _within(Duration? last) {
    if (last == null || _samples.isEmpty) return _samples;
    final from = _samples.last.at.subtract(last);
    return [
      for (final sample in _samples)
        if (!sample.at.isBefore(from)) sample,
    ];
  }

  /// Sums up the log, or only its [last] stretch. `null` while it is empty.
  ///
  /// The strengths cover only measurements on the technology in use now,
  /// because the dBm of a GSM cell and an LTE cell are different things.
  SignalSummary? summary({Duration? last}) {
    final samples = _within(last);
    if (samples.isEmpty) return null;
    var changes = 0;
    for (var i = 1; i < samples.length; i++) {
      if (samples[i].cell.airId != samples[i - 1].cell.airId) changes++;
    }
    final technology = samples.last.cell.technology;
    final values = [
      for (final sample in samples)
        if (sample.cell.technology == technology) sample.cell.dbm!,
    ];
    final mean = values.reduce((a, b) => a + b) / values.length;
    final squares = values.fold(
      0.0,
      (sum, dbm) => sum + (dbm - mean) * (dbm - mean),
    );
    return SignalSummary._(
      count: values.length,
      lowest: values.reduce(math.min),
      highest: values.reduce(math.max),
      mean: mean,
      deviation: math.sqrt(squares / values.length),
      cellChanges: changes,
      span: samples.last.at.difference(samples.first.at),
    );
  }

  /// The cells that were in use, the most used first.
  List<CellShare> get cells {
    final byCell = <Object, List<CellReading>>{};
    for (final sample in _samples) {
      (byCell[sample.cell.airId] ??= []).add(sample.cell);
    }
    return [
      for (final readings in byCell.values)
        CellShare._(
          readings.last,
          readings.length,
          readings.length / _samples.length,
          readings.fold(0, (sum, cell) => sum + cell.dbm!) / readings.length,
        ),
    ]..sort((a, b) => b.count.compareTo(a.count));
  }

  static const _columns = [
    'time',
    'technology',
    'band',
    'frequency_mhz',
    'channel',
    'physical_cell_id',
    'mcc',
    'mnc',
    'area_code',
    'cell_id',
    'dbm',
    'rsrp',
    'rsrq',
    'sinr',
    'level',
    'timing_advance',
  ];

  static List<Object?> _row(SignalSample sample) {
    final cell = sample.cell;
    return [
      sample.at.toUtc().toIso8601String(),
      cell.technology.label,
      cell.bandLabel,
      cell.frequencyMhz,
      cell.channel,
      cell.physicalCellId,
      cell.mcc,
      cell.mnc,
      cell.areaCode,
      cell.cellId,
      cell.dbm,
      cell.rsrp,
      cell.rsrq,
      cell.sinr,
      cell.level.index,
      cell.timingAdvance,
    ];
  }

  /// The log as comma-separated values with a header, one measurement a line.
  /// A missing value is an empty field, and times are in UTC.
  String toCsv() => [
    _columns.join(','),
    for (final sample in _samples)
      _row(sample).map((value) => value ?? '').join(','),
    '',
  ].join('\n');

  /// The log as a JSON array of objects with the names of [toCsv].
  String toJson() => jsonEncode([
    for (final sample in _samples) Map.fromIterables(_columns, _row(sample)),
  ]);
}
