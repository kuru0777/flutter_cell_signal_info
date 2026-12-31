import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';

/// Why a file could not be read as cell records.
enum RecordsProblem {
  /// It holds no rows in OpenCelliD's format.
  notRecords,

  /// It holds more cells than a phone should keep, such as the whole world.
  tooLarge,
}

class RecordsException implements Exception {
  const RecordsException(this.problem);

  final RecordsProblem problem;

  @override
  String toString() => 'RecordsException(${problem.name})';
}

/// Where cells were heard, from an OpenCelliD export that the person picked.
///
/// The lookup happens in here, so no cell identity leaves the phone. The file is
/// turned into a sorted table of fixed-size rows, which a binary search reads
/// without unpacking it.
class CellRecords {
  CellRecords._(this._data)
    : length = _data.getUint32(4),
      newest = DateTime.fromMillisecondsSinceEpoch(
        _data.getUint32(8) * 1000,
        isUtc: true,
      );

  static const _magic = 0x43534931; // CSI1
  static const _headBytes = 12;
  static const _rowBytes = 20;

  /// Turkey has some hundred thousand; the whole world has tens of millions.
  static const maxCells = 3000000;

  final ByteData _data;

  /// How many cells it holds.
  final int length;

  /// When the last of them was heard, which is close to the day of the export.
  final DateTime newest;

  /// Opens a table that [import] wrote, or `null` if it is damaged.
  static Future<CellRecords?> open(File file) async {
    if (!file.existsSync()) return null;
    final bytes = await file.readAsBytes();
    final data = ByteData.sublistView(bytes);
    if (data.lengthInBytes < _headBytes || data.getUint32(0) != _magic) {
      return null;
    }
    final records = CellRecords._(data);
    return data.lengthInBytes == _headBytes + records.length * _rowBytes
        ? records
        : null;
  }

  /// Reads an export, plain or gzipped, and writes the table to [target].
  /// Works in the background. Throws a [RecordsException].
  static Future<void> import(String source, String target) =>
      Isolate.run(() => _import(source, target));

  static Future<void> _import(String source, String target) async {
    final file = File(source);
    final head = await file.openRead(0, 2).expand((bytes) => bytes).toList();
    final zipped = head.length == 2 && head[0] == 0x1f && head[1] == 0x8b;
    final bytes = file.openRead();
    final lines = (zipped ? bytes.transform(gzip.decoder) : bytes)
        .transform(latin1.decoder)
        .transform(const LineSplitter());

    final keys = <int>[];
    final latitudes = <int>[];
    final longitudes = <int>[];
    final reaches = <int>[];
    var newest = 0;
    try {
      await for (final line in lines) {
        final row = line.split(',');
        if (row.length < 13) continue;
        final key = _keyOf(
          row[0],
          int.tryParse(row[1]),
          int.tryParse(row[2]),
          int.tryParse(row[3]),
          int.tryParse(row[4]),
        );
        final longitude = double.tryParse(row[6]);
        final latitude = double.tryParse(row[7]);
        if (key == null || longitude == null || latitude == null) continue;
        if (latitude.abs() > 90 || longitude.abs() > 180) continue;
        if (keys.length >= maxCells) {
          throw const RecordsException(RecordsProblem.tooLarge);
        }
        keys.add(key);
        newest = math.max(newest, int.tryParse(row[12]) ?? 0);
        latitudes.add((latitude * 1e6).round());
        longitudes.add((longitude * 1e6).round());
        reaches.add((int.tryParse(row[8]) ?? 0).clamp(0, 0xFFFFFFFF));
      }
    } on FormatException {
      throw const RecordsException(RecordsProblem.notRecords);
    }
    if (keys.isEmpty) throw const RecordsException(RecordsProblem.notRecords);

    final order = List<int>.generate(keys.length, (i) => i)
      ..sort((a, b) => keys[a].compareTo(keys[b]));
    final table = Uint8List(_headBytes + keys.length * _rowBytes);
    final data = ByteData.sublistView(table)
      ..setUint32(0, _magic)
      ..setUint32(4, keys.length)
      ..setUint32(8, newest.clamp(0, 0xFFFFFFFF));
    for (final (row, from) in order.indexed) {
      final at = _headBytes + row * _rowBytes;
      data
        ..setInt64(at, keys[from])
        ..setInt32(at + 8, latitudes[from])
        ..setInt32(at + 12, longitudes[from])
        ..setUint32(at + 16, reaches[from]);
    }
    // Written beside and then moved, so that a broken write keeps the old one.
    final fresh = File('$target.new');
    await fresh.writeAsBytes(table, flush: true);
    await fresh.rename(target);
  }

  static const _radios = {'GSM': 1, 'UMTS': 2, 'LTE': 3, 'NR': 4};

  /// One number for a cell: radio, country, network and identity.
  static int? _keyOf(String radio, int? mcc, int? net, int? area, int? cell) {
    final kind = _radios[radio];
    if (kind == null || mcc == null || net == null || cell == null) return null;
    if (mcc > 999 || net > 999 || cell < 0 || cell >= 1 << 36) return null;
    // Only GSM uses a cell number again in the next area.
    final identity = kind == 1 ? ((area ?? 0) << 16) + cell : cell;
    return (((kind << 10) + mcc) << 46) + (net << 36) + identity;
  }

  int _keyAt(int row) => _data.getInt64(_headBytes + row * _rowBytes);

  /// The first row whose key is not below [key].
  int _find(int key) {
    var low = 0;
    var high = length;
    while (low < high) {
      final middle = (low + high) >> 1;
      _keyAt(middle) < key ? low = middle + 1 : high = middle;
    }
    return low;
  }

  /// Where the tower of [cell] is recorded, or `null` if it is not.
  ///
  /// The cells of one LTE site are averaged. Each was heard mostly on its own
  /// side of the tower, so together they come closer to it.
  TowerEstimate? lookUp(CellReading cell) {
    final radio = switch (cell.technology) {
      CellTechnology.gsm => 'GSM',
      CellTechnology.wcdma => 'UMTS',
      CellTechnology.lte => 'LTE',
      CellTechnology.nr => 'NR',
      _ => '',
    };
    final id = cell.cellId;
    if (id == null) return null;
    final lte = cell.technology == CellTechnology.lte;
    final from = _keyOf(
      radio,
      int.tryParse(cell.mcc ?? ''),
      int.tryParse(cell.mnc ?? ''),
      cell.areaCode,
      lte ? id & ~0xFF : id,
    );
    if (from == null) return null;
    final to = from + (lte ? 0xFF : 0);

    final places = <(double, double, double)>[];
    for (var row = _find(from); row < length && _keyAt(row) <= to; row++) {
      final at = _headBytes + row * _rowBytes + 8;
      places.add((
        _data.getInt32(at) / 1e6,
        _data.getInt32(at + 4) / 1e6,
        _data.getUint32(at + 8).toDouble(),
      ));
    }
    if (places.isEmpty) return null;
    double mean(double Function((double, double, double)) of) =>
        places.fold(0.0, (sum, place) => sum + of(place)) / places.length;
    // The reach of a cell is how far away it was heard. Its tower is somewhere
    // in there, and more sides narrow it down.
    final reach = mean((place) => place.$3).clamp(500.0, 15000.0);
    return TowerEstimate.recorded(
      latitude: mean((place) => place.$1),
      longitude: mean((place) => place.$2),
      radiusMeters: math.max(
        reach / math.sqrt(math.min(places.length, 6)),
        300,
      ),
    );
  }
}
