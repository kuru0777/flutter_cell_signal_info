import 'cell_reading.dart';

/// The mobile network and every cell the phone can hear, from one read.
class CellularInfo {
  /// Creates a snapshot.
  const CellularInfo({
    this.operatorName,
    this.operatorCode,
    this.networkType,
    this.isRoaming = false,
    this.cells = const [],
  });

  /// Creates a snapshot from the platform's reply.
  factory CellularInfo.fromMap(Map<Object?, Object?> map) {
    final operatorCode = map['operatorCode'] as String?;
    final cells =
        (map['cells'] as List<Object?>? ?? const [])
            .whereType<Map<Object?, Object?>>()
            .map(CellReading.tryFromMap)
            .nonNulls
            .toList()
          ..sort((a, b) => _byUse(a, b, operatorCode));
    return CellularInfo(
      operatorName: map['operatorName'] as String?,
      operatorCode: operatorCode,
      networkType: map['networkType'] as String?,
      isRoaming: map['isRoaming'] == true,
      cells: List.unmodifiable(cells),
    );
  }

  static int _byUse(CellReading a, CellReading b, String? operatorCode) {
    final byUse = a.connection.index.compareTo(b.connection.index);
    if (byUse != 0) return byUse;
    // With two SIMs each has a primary cell. The one of this network goes first,
    // or a stronger cell of the other SIM would pass for it.
    if (a.connection == CellConnection.primary && operatorCode != null) {
      final aOwn = '${a.mcc}${a.mnc}' == operatorCode;
      final bOwn = '${b.mcc}${b.mnc}' == operatorCode;
      if (aOwn != bOwn) return aOwn ? -1 : 1;
    }
    return (b.dbm ?? -999).compareTo(a.dbm ?? -999);
  }

  /// The operator's display name, or `null` when out of service.
  final String? operatorName;

  /// The operator's MCC and MNC together, such as `28601`.
  final String? operatorCode;

  /// The data network in use: `LTE`, `NR`, `HSPA+` and so on. `null` without
  /// `READ_PHONE_STATE`, or when the phone has no data connection.
  ///
  /// On 5G that is anchored on LTE, Android reports `LTE` here; the 5G carrier
  /// then shows up in [cells] as [CellConnection.secondary], on phones that
  /// report it.
  final String? networkType;

  /// Whether the phone is roaming.
  final bool isRoaming;

  /// Every cell in the read: those in use first, then by strength.
  ///
  /// On a phone with two SIMs Android lists the cells of both, and does not say
  /// which belongs to which. [CellReading.mcc] and [CellReading.mnc] do, where
  /// the SIMs are of different operators.
  final List<CellReading> cells;

  /// The cell the phone is registered on, or `null` without service.
  ///
  /// With two SIMs it is the one of the SIM that carries the data, by its
  /// [operatorCode]. If both are of one operator, it is the stronger one.
  CellReading? get servingCell => cells
      .where((cell) => cell.connection == CellConnection.primary)
      .firstOrNull;

  /// The cells that the phone hears but does not use.
  Iterable<CellReading> get neighbors => cells.where((cell) => !cell.isServing);
}
