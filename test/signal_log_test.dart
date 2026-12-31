import 'dart:convert';

import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';
import 'package:flutter_test/flutter_test.dart';

final _start = DateTime.utc(2026, 12, 31, 12);

CellReading lte(
  int dbm, {
  int second = 0,
  int pci = 1,
  int channel = 1300,
  double? sinr,
  int? rsrq,
  SignalLevel level = SignalLevel.good,
  CellConnection connection = CellConnection.primary,
}) => CellReading(
  technology: CellTechnology.lte,
  connection: connection,
  level: level,
  dbm: dbm,
  rsrp: dbm,
  sinr: sinr,
  rsrq: rsrq,
  physicalCellId: pci,
  channel: channel,
  measuredAt: _start.add(Duration(seconds: second)),
);

CellularInfo read(CellReading cell, [List<CellReading> others = const []]) =>
    CellularInfo(cells: [cell, ...others]);

void main() {
  group('SignalLog', () {
    test('drops a repeated measurement and a read without service', () {
      final log = SignalLog();
      expect(log.add(read(lte(-90, second: 1))), isTrue);
      expect(log.add(read(lte(-90, second: 1))), isFalse);
      expect(log.add(const CellularInfo()), isFalse);
      expect(log.add(read(lte(-90, second: 2))), isTrue);
      expect(log.samples, hasLength(2));
    });

    test('keeps the newest up to its capacity', () {
      final log = SignalLog(capacity: 3);
      for (var i = 0; i < 5; i++) {
        log.add(read(lte(-90 - i, second: i)));
      }
      expect(log.samples.map((s) => s.cell.dbm), [-92, -93, -94]);
    });

    test('sums up, all of it or the last stretch', () {
      final log = SignalLog();
      expect(log.summary(), isNull);
      log
        ..add(read(lte(-100, second: 0)))
        ..add(read(lte(-90, second: 50, pci: 2)))
        ..add(read(lte(-80, second: 60)));
      final all = log.summary()!;
      expect((all.lowest, all.highest, all.count), (-100, -80, 3));
      expect(all.mean, -90);
      expect(all.deviation, closeTo(8.165, 0.001));
      expect(all.cellChanges, 2);
      expect(all.span, const Duration(minutes: 1));
      final last = log.summary(last: const Duration(seconds: 10))!;
      expect((last.lowest, last.count, last.cellChanges), (-90, 2, 1));
    });

    test('does not mix the dBm of two technologies', () {
      final log = SignalLog()
        ..add(
          CellularInfo(
            cells: [
              CellReading(
                technology: CellTechnology.gsm,
                connection: CellConnection.primary,
                level: SignalLevel.great,
                dbm: -60,
                measuredAt: _start,
              ),
            ],
          ),
        )
        ..add(read(lte(-100, second: 5)));
      final summary = log.summary()!;
      expect((summary.highest, summary.count), (-100, 1));
      expect(summary.cellChanges, 1);
    });

    test('says how much each cell was used', () {
      final log = SignalLog()
        ..add(read(lte(-100, second: 0, pci: 2)))
        ..add(read(lte(-90, second: 1)))
        ..add(read(lte(-92, second: 2)))
        ..add(read(lte(-94, second: 3)));
      expect(log.cells.map((c) => c.cell.physicalCellId), [1, 2]);
      expect(log.cells.first.share, 0.75);
      expect(log.cells.first.mean, -92);
    });

    test('exports CSV and JSON with empty places for missing values', () {
      final log = SignalLog()..add(read(lte(-90, sinr: 7.5)));
      final lines = log.toCsv().trim().split('\n');
      expect(lines, hasLength(2));
      expect(lines[1].split(','), hasLength(lines[0].split(',').length));
      expect(
        lines[1],
        '2026-12-31T12:00:00.000Z,LTE,B3,1815.0,1300,1,,,,,-90,-90,,7.5,3,',
      );
      final json = jsonDecode(log.toJson()) as List<Object?>;
      expect(json.single, containsPair('sinr', 7.5));
      expect(json.single, containsPair('cell_id', null));
    });
  });

  group('SignalFinding', () {
    test('finds nothing wrong with a strong clean signal', () {
      expect(SignalFinding.of(read(lte(-80, sinr: 20))), isEmpty);
      expect(SignalFinding.of(const CellularInfo()), isEmpty);
    });

    test('tells weak power from noise', () {
      expect(SignalFinding.of(read(lte(-112, sinr: 1))), [
        SignalFinding.weakPower,
      ]);
      expect(SignalFinding.of(read(lte(-80, sinr: 1))), [
        SignalFinding.interference,
      ]);
      // RSRQ stands in only where the phone has no SINR.
      expect(SignalFinding.of(read(lte(-80, rsrq: -17))), [
        SignalFinding.interference,
      ]);
      expect(SignalFinding.of(read(lte(-80, sinr: 15, rsrq: -17))), isEmpty);
    });

    test('sees the edge only on the same channel', () {
      CellReading other(int dbm, int channel) => lte(
        dbm,
        pci: 9,
        channel: channel,
        connection: CellConnection.neighbor,
      );
      expect(SignalFinding.of(read(lte(-90), [other(-92, 1300)])), [
        SignalFinding.cellEdge,
      ]);
      expect(SignalFinding.of(read(lte(-90), [other(-92, 6300)])), isEmpty);
      expect(SignalFinding.of(read(lte(-90), [other(-99, 1300)])), isEmpty);
      // The cell in use itself, heard by a second SIM.
      final again = lte(-90, connection: CellConnection.neighbor);
      expect(SignalFinding.of(read(lte(-90), [again])), isEmpty);
    });

    test('blames the frequency only when the signal is weak', () {
      expect(
        SignalFinding.of(read(lte(-110, channel: 3050))),
        contains(SignalFinding.highBand),
      );
      expect(SignalFinding.of(read(lte(-85, channel: 3050))), isEmpty);
    });

    test('needs the log for what takes time', () {
      final log = SignalLog();
      for (var i = 0; i < 8; i++) {
        log.add(read(lte(i.isEven ? -75 : -95, second: i, pci: i % 2)));
      }
      final now = read(lte(-85));
      expect(SignalFinding.of(now), isEmpty);
      expect(SignalFinding.of(now, log), [
        SignalFinding.hopping,
        SignalFinding.unsteady,
      ]);
    });
  });
}
