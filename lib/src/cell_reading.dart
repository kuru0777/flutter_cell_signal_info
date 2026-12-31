import 'channel_frequency.dart';

/// The radio technology of a cell.
enum CellTechnology {
  /// GSM, 2G.
  gsm('GSM', 2),

  /// CDMA2000, 3G.
  cdma('CDMA', 3),

  /// WCDMA (UMTS and HSPA), 3G.
  wcdma('WCDMA', 3),

  /// TD-SCDMA, 3G.
  tdscdma('TD-SCDMA', 3),

  /// LTE, 4G.
  lte('LTE', 4),

  /// New Radio, 5G.
  nr('NR', 5);

  const CellTechnology(this.label, this.generation);

  /// The usual name, such as `LTE`.
  final String label;

  /// The mobile generation, 2 to 5.
  final int generation;
}

/// How the phone is using a cell.
enum CellConnection {
  /// The cell the phone is registered on.
  primary,

  /// A second cell in use at the same time, as with carrier aggregation or 5G
  /// that is anchored on an LTE cell.
  secondary,

  /// A neighbour that the phone hears but does not use.
  neighbor,
}

/// Android's own 0 to 4 rating of a signal, the one behind the status bar icon.
///
/// The thresholds are set by Android and by the operator, not by this package.
enum SignalLevel {
  /// No usable signal, or none reported.
  none,

  /// One bar.
  poor,

  /// Two bars.
  moderate,

  /// Three bars.
  good,

  /// Four bars.
  great;

  /// The level for Android's rating; anything outside 0 to 4 is [none].
  static SignalLevel fromPlatform(Object? value) =>
      value is int && value >= 0 && value < values.length
      ? values[value]
      : none;
}

/// A distance band that a timing measurement places the cell in.
class DistanceRange {
  /// Creates a range in metres.
  const DistanceRange(this.minMeters, this.maxMeters);

  /// The near edge, in metres.
  final double minMeters;

  /// The far edge, in metres.
  final double maxMeters;

  @override
  String toString() => '${minMeters.round()} to ${maxMeters.round()} m';
}

/// One cell that the phone can hear, as Android reported it.
///
/// Which fields are filled depends on the technology, the Android version and
/// the phone's modem. Neighbours usually report a strength and a channel but no
/// [cellId]. A missing value is always `null`.
class CellReading {
  /// Creates a reading.
  const CellReading({
    required this.technology,
    required this.connection,
    required this.level,
    this.dbm,
    this.mcc,
    this.mnc,
    this.areaCode,
    this.cellId,
    this.physicalCellId,
    this.channel,
    this.platformBands = const [],
    this.bandwidthKhz,
    this.rsrp,
    this.rsrq,
    this.sinr,
    this.rssi,
    this.timingAdvance,
    this.measuredAt,
  });

  /// Creates a reading from the platform's reply, or `null` if the technology
  /// is one this package does not know.
  static CellReading? tryFromMap(Map<Object?, Object?> map) {
    final technology = CellTechnology.values.asNameMap()[map['technology']];
    if (technology == null) return null;
    final measuredAt = map['measuredAt'] as int?;
    return CellReading(
      technology: technology,
      connection:
          CellConnection.values.asNameMap()[map['connection']] ??
          CellConnection.neighbor,
      level: SignalLevel.fromPlatform(map['level']),
      dbm: map['dbm'] as int?,
      mcc: map['mcc'] as String?,
      mnc: map['mnc'] as String?,
      areaCode: map['areaCode'] as int?,
      cellId: map['cellId'] as int?,
      physicalCellId: map['physicalCellId'] as int?,
      channel: map['channel'] as int?,
      platformBands: List<int>.unmodifiable(
        (map['bands'] as List<Object?>? ?? const []).whereType<int>(),
      ),
      bandwidthKhz: map['bandwidthKhz'] as int?,
      rsrp: map['rsrp'] as int?,
      rsrq: map['rsrq'] as int?,
      sinr: (map['sinr'] as num?)?.toDouble(),
      rssi: map['rssi'] as int?,
      timingAdvance: map['timingAdvance'] as int?,
      measuredAt: measuredAt == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(measuredAt),
    );
  }

  /// The radio technology.
  final CellTechnology technology;

  /// How the phone is using this cell.
  final CellConnection connection;

  /// Android's 0 to 4 rating of the signal.
  final SignalLevel level;

  /// Signal strength in dBm. For LTE and NR this is the same figure as [rsrp],
  /// so it can't be compared with the [dbm] of a GSM or WCDMA cell.
  final int? dbm;

  /// Mobile country code, such as `286`.
  final String? mcc;

  /// Mobile network code, such as `01`. The leading zero is part of it.
  final String? mnc;

  /// Tracking area code (LTE, NR) or location area code (GSM, WCDMA).
  final int? areaCode;

  /// The cell's network-wide identity: CI on LTE, NCI on NR, CID on GSM and
  /// WCDMA. Real, and precise enough to look up roughly where the phone is, so
  /// treat it as location data.
  final int? cellId;

  /// The local identity used on the air: PCI (LTE, NR), PSC (WCDMA) or BSIC
  /// (GSM). Neighbouring sites reuse the same values.
  final int? physicalCellId;

  /// The downlink channel number: EARFCN, NR-ARFCN, UARFCN or ARFCN.
  final int? channel;

  /// The bands that Android lists for the cell (Android 11 and later).
  final List<int> platformBands;

  /// Channel bandwidth in kHz, where reported.
  final int? bandwidthKhz;

  /// Reference signal received power in dBm (LTE and NR).
  final int? rsrp;

  /// Reference signal received quality in dB (LTE and NR).
  final int? rsrq;

  /// Signal to interference and noise ratio in dB (LTE and NR).
  final double? sinr;

  /// Received signal strength indicator in dBm (GSM, WCDMA, and LTE from
  /// Android 10).
  final int? rssi;

  /// Raw timing advance: steps on LTE and GSM, microseconds on NR. Most phones
  /// report it only while data is moving, and many never do.
  final int? timingAdvance;

  /// When the modem took the measurement, which can be some seconds before the
  /// read.
  final DateTime? measuredAt;

  /// Whether the phone is using this cell.
  bool get isServing => connection != CellConnection.neighbor;

  /// The operating band. On LTE the channel number names it; otherwise it is
  /// the first of [platformBands].
  int? get band {
    if (technology == CellTechnology.lte && channel != null) {
      final band = lteBandOf(channel!);
      if (band != null) return band.band;
    }
    return platformBands.firstOrNull;
  }

  /// The band as it is usually written: `B3` for LTE, `n78` for NR.
  String? get bandLabel => switch ((band, technology)) {
    (null, _) => null,
    (final band, CellTechnology.nr) => 'n$band',
    (final band, _) => 'B$band',
  };

  /// The downlink frequency in MHz, computed from [channel] with the 3GPP
  /// formula for the technology.
  double? get frequencyMhz {
    final channel = this.channel;
    if (channel == null) return null;
    return switch (technology) {
      CellTechnology.lte => lteFrequencyMhz(channel),
      CellTechnology.nr => nrFrequencyMhz(channel),
      CellTechnology.wcdma => wcdmaFrequencyMhz(channel),
      CellTechnology.gsm => gsmFrequencyMhz(channel, mcc: mcc),
      CellTechnology.cdma || CellTechnology.tdscdma => null,
    };
  }

  /// How far the radio path to the cell is, from [timingAdvance].
  ///
  /// This is a timing measurement and not a guess from signal strength. It is
  /// the length of the path, so reflections make it longer than the straight
  /// line. `null` when the phone reports no timing advance, which is common.
  DistanceRange? get distance {
    final steps = timingAdvance;
    if (steps == null || steps < 0) return null;
    // One step is half of what light covers in it, because it is a round trip:
    // 16 Ts on LTE, one bit period on GSM, one microsecond on NR.
    final double? step = switch (technology) {
      CellTechnology.lte => 78.07,
      CellTechnology.gsm => 553.46,
      CellTechnology.nr => 149.9,
      _ => null,
    };
    if (step == null) return null;
    return DistanceRange(steps * step, (steps + 1) * step);
  }

  /// `mcc-mnc-area-cell`, the key that public cell databases such as OpenCelliD
  /// are searched by, or `null` if any part is missing.
  ///
  /// This package makes no such search: it opens no network connection at all.
  String? get globalId {
    if (mcc == null || mnc == null || areaCode == null || cellId == null) {
      return null;
    }
    return '$mcc-$mnc-$areaCode-$cellId';
  }

  /// Tells this cell from the others in earshot, also where the phone reports no
  /// [cellId]: the technology, the channel and the physical identity.
  ///
  /// Use it to follow one cell from read to read. It is not unique beyond the
  /// neighbourhood.
  Object get airId => (technology, channel, physicalCellId);

  @override
  String toString() =>
      'CellReading(${technology.label} ${bandLabel ?? 'band ?'}, '
      '${dbm ?? '?'} dBm, ${connection.name})';
}
