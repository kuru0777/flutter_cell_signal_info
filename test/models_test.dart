import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';
import 'package:flutter_test/flutter_test.dart';

// MCC 001 is reserved for test networks, so these readings are of no real cell.
const Map<Object?, Object?> lte = {
  'technology': 'lte',
  'connection': 'primary',
  'level': 3,
  'dbm': -91,
  'mcc': '001',
  'mnc': '01',
  'areaCode': 4021,
  'cellId': 1234567,
  'physicalCellId': 214,
  'channel': 1300,
  'bands': [3],
  'bandwidthKhz': 20000,
  'rsrp': -91,
  'rsrq': -11,
  'sinr': 12.4,
  'rssi': -63,
  'timingAdvance': 9,
  'measuredAt': 1767225600000,
};

CellReading read(Map<Object?, Object?> map) => CellReading.tryFromMap(map)!;

void main() {
  group('CellReading', () {
    test('carries every field across', () {
      final cell = read(lte);
      expect(cell.technology, CellTechnology.lte);
      expect(cell.technology.generation, 4);
      expect(cell.connection, CellConnection.primary);
      expect(cell.isServing, isTrue);
      expect(cell.level, SignalLevel.good);
      expect(cell.dbm, -91);
      expect(cell.rsrp, -91);
      expect(cell.rsrq, -11);
      expect(cell.sinr, 12.4);
      expect(cell.rssi, -63);
      expect(cell.bandwidthKhz, 20000);
      expect(cell.bandLabel, 'B3');
      expect(cell.frequencyMhz, closeTo(1815, 0.001));
      expect(cell.globalId, '001-01-4021-1234567');
      expect(cell.measuredAt!.millisecondsSinceEpoch, 1767225600000);
    });

    test('keeps what the phone did not report as null', () {
      final cell = read({'technology': 'lte', 'connection': 'neighbor'});
      expect(cell.isServing, isFalse);
      expect(cell.level, SignalLevel.none);
      expect(cell.dbm, isNull);
      expect(cell.rsrp, isNull);
      expect(cell.sinr, isNull);
      expect(cell.cellId, isNull);
      expect(cell.band, isNull);
      expect(cell.bandLabel, isNull);
      expect(cell.frequencyMhz, isNull);
      expect(cell.distance, isNull);
      expect(cell.globalId, isNull);
      expect(cell.measuredAt, isNull);
    });

    test('takes the NR band from Android, because NR channels overlap', () {
      final cell = read({
        'technology': 'nr',
        'connection': 'secondary',
        'channel': 636666,
        'bands': [78, 77],
      });
      expect(cell.isServing, isTrue);
      expect(cell.bandLabel, 'n78');
      expect(cell.frequencyMhz, closeTo(3549.99, 0.001));
    });

    test('measures distance from timing, never from strength', () {
      final range = read(lte).distance!;
      expect(range.minMeters, closeTo(702.6, 0.1));
      expect(range.maxMeters, closeTo(780.7, 0.1));

      final gsm = read({'technology': 'gsm', 'timingAdvance': 0}).distance!;
      expect(gsm.minMeters, 0);
      expect(gsm.maxMeters, closeTo(553.5, 0.1));

      expect(read({...lte, 'timingAdvance': null}).distance, isNull);
      expect(read({'technology': 'wcdma', 'dbm': -70}).distance, isNull);
    });

    test('skips a technology it does not know', () {
      expect(CellReading.tryFromMap({'technology': '6g'}), isNull);
    });
  });

  group('CellularInfo', () {
    test('puts the cells in use first, then the strongest', () {
      final info = CellularInfo.fromMap({
        'operatorName': 'Test',
        'cells': [
          {'technology': 'lte', 'connection': 'neighbor', 'dbm': -110},
          {'technology': 'lte', 'connection': 'neighbor'},
          {'technology': 'lte', 'connection': 'neighbor', 'dbm': -80},
          {'technology': 'nr', 'connection': 'secondary', 'dbm': -100},
          lte,
          {'technology': 'unheard of', 'dbm': -50},
        ],
      });
      expect(info.cells.map((c) => c.dbm), [-91, -100, -80, -110, null]);
      expect(info.servingCell!.dbm, -91);
      expect(info.neighbors, hasLength(3));
    });

    test('takes the serving cell of the network, not of the other SIM', () {
      final other = {...lte}
        ..addAll({'mnc': '02', 'dbm': -70, 'physicalCellId': 7});
      CellularInfo read(String? code) => CellularInfo.fromMap({
        'operatorCode': code,
        'cells': [other, lte],
      });
      expect(read('00101').servingCell!.mnc, '01');
      expect(read('00102').servingCell!.mnc, '02');
      // Abroad or on a shared network the codes can differ. Then strength decides.
      expect(read('00199').servingCell!.dbm, -70);
      expect(read(null).servingCell!.dbm, -70);
    });

    test('is empty without service', () {
      final info = CellularInfo.fromMap({'cells': <Object?>[]});
      expect(info.servingCell, isNull);
      expect(info.operatorName, isNull);
      expect(info.networkType, isNull);
    });
  });

  group('WifiInfo', () {
    WifiInfo at(int? mhz) => WifiInfo.fromMap({'frequencyMhz': mhz});

    test('works out channel and band from the frequency', () {
      expect(at(2412).channel, 1);
      expect(at(2472).channel, 13);
      expect(at(2484).channel, 14);
      expect(at(2437).bandLabel, '2.4 GHz');
      expect(at(5180).channel, 36);
      expect(at(5825).channel, 165);
      expect(at(5180).bandLabel, '5 GHz');
      expect(at(5955).channel, 1);
      expect(at(5935).channel, 2);
      expect(at(6135).channel, 37);
      expect(at(6135).bandLabel, '6 GHz');
      expect(at(null).channel, isNull);
      expect(at(60480).bandLabel, isNull);
    });

    test('leaves a hidden name hidden', () {
      final wifi = WifiInfo.fromMap({'level': 4, 'rssi': -50});
      expect(wifi.ssid, isNull);
      expect(wifi.security, isNull);
      expect(wifi.level, SignalLevel.great);
    });
  });

  test('RadioAccess allows cell reads only when all three are there', () {
    RadioAccess access(bool telephony, bool location, bool on) =>
        RadioAccess.fromMap({
          'hasTelephony': telephony,
          'fineLocation': location,
          'locationOn': on,
        });
    expect(access(true, true, true).canReadCells, isTrue);
    expect(access(false, true, true).canReadCells, isFalse);
    expect(access(true, false, true).canReadCells, isFalse);
    expect(access(true, true, false).canReadCells, isFalse);
    expect(access(true, true, true).phoneState, isFalse);
  });
}
