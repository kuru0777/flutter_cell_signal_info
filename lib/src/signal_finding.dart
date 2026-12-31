import 'cell_reading.dart';
import 'cellular_info.dart';
import 'signal_log.dart';

/// Something in the measurements that holds the connection back.
///
/// Each one is a plain rule over reported values, given with it, so that an app
/// can explain it. None of them predicts how much an action would gain.
enum SignalFinding {
  /// The cell arrives weakly: RSRP below -105 dBm, or on 2G and 3G Android's
  /// rating of one bar or none.
  weakPower,

  /// The power is fine, but noise or other cells cover it: SINR below 5 dB, or
  /// where the phone reports none, RSRQ below -15 dB.
  interference,

  /// Another cell on the same channel is at most 3 dB weaker, so the phone is
  /// on the edge between the two.
  cellEdge,

  /// The signal is weak and its frequency is above 2 GHz, which walls stop more
  /// than a low one.
  highBand,

  /// The strength moved around with a standard deviation above 5 dB in the last
  /// minute.
  unsteady,

  /// The phone changed cells at least three times in the last five minutes.
  hopping,

  /// The phone is on 2G or 3G.
  oldNetwork,

  /// The phone is roaming.
  roaming;

  /// Looks through a read, and through [log] for what takes time to see. The
  /// most important finding comes first. An empty list means that nothing in
  /// the measurements stands out as bad.
  static List<SignalFinding> of(CellularInfo info, [SignalLog? log]) {
    final cell = info.servingCell;
    if (cell == null) return const [];
    final old = cell.technology.generation < 4;
    final rsrp = cell.rsrp;
    final weak = rsrp != null
        ? rsrp < -105
        : cell.level.index <= SignalLevel.poor.index;
    final sinr = cell.sinr;
    final rsrq = cell.rsrq;
    final noisy = sinr != null ? sinr < 5 : rsrq != null && rsrq < -15;
    final edge =
        cell.dbm != null &&
        cell.channel != null &&
        info.neighbors.any(
          (other) =>
              other.technology == cell.technology &&
              other.channel == cell.channel &&
              // A second SIM can hear this very cell as a neighbour.
              other.airId != cell.airId &&
              other.dbm != null &&
              other.dbm! >= cell.dbm! - 3,
        );
    final mhz = cell.frequencyMhz;
    final minute = log?.summary(last: const Duration(minutes: 1));
    final minutes = log?.summary(last: const Duration(minutes: 5));
    return [
      if (weak) weakPower,
      if (noisy && !weak) interference,
      if (edge) cellEdge,
      if (weak && mhz != null && mhz > 2000) highBand,
      if (old) oldNetwork,
      if (minutes != null && minutes.cellChanges >= 3) hopping,
      if (minute != null && minute.count >= 5 && minute.deviation > 5) unsteady,
      if (info.isRoaming) roaming,
    ];
  }
}
