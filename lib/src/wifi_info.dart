import 'cell_reading.dart' show SignalLevel;

/// The Wi-Fi network the phone is connected to.
class WifiInfo {
  /// Creates a reading.
  const WifiInfo({
    required this.level,
    this.ssid,
    this.bssid,
    this.rssi,
    this.frequencyMhz,
    this.channelWidthMhz,
    this.security,
    this.standard,
    this.txMbps,
    this.rxMbps,
  });

  /// Creates a reading from the platform's reply.
  factory WifiInfo.fromMap(Map<Object?, Object?> map) => WifiInfo(
    level: SignalLevel.fromPlatform(map['level']),
    ssid: map['ssid'] as String?,
    bssid: map['bssid'] as String?,
    rssi: map['rssi'] as int?,
    frequencyMhz: map['frequencyMhz'] as int?,
    channelWidthMhz: map['channelWidthMhz'] as int?,
    security: map['security'] as String?,
    standard: map['standard'] as int?,
    txMbps: map['txMbps'] as int?,
    rxMbps: map['rxMbps'] as int?,
  );

  /// Android's 0 to 4 rating of the signal.
  final SignalLevel level;

  /// The network's name. `null` without `ACCESS_FINE_LOCATION`, or with
  /// location switched off.
  final String? ssid;

  /// The access point's hardware address, under the same conditions as [ssid].
  /// Treat it as location data.
  final String? bssid;

  /// Signal strength in dBm.
  final int? rssi;

  /// The primary channel's centre frequency in MHz.
  final int? frequencyMhz;

  /// Channel width in MHz, from the last scan that heard this access point.
  final int? channelWidthMhz;

  /// The security in use, such as `WPA2` or `WPA3`. `null` when Android does
  /// not say.
  final String? security;

  /// The Wi-Fi generation, 4 to 7 (Android 11 and later).
  final int? standard;

  /// Transmit link speed in Mbit/s. A property of the radio link, not a
  /// measured throughput.
  final int? txMbps;

  /// Receive link speed in Mbit/s (Android 10 and later).
  final int? rxMbps;

  /// The channel number that [frequencyMhz] belongs to (IEEE 802.11).
  int? get channel => switch (frequencyMhz) {
    null => null,
    2484 => 14,
    final f when f >= 2412 && f <= 2472 => (f - 2407) ~/ 5,
    final f when f >= 5160 && f <= 5885 => (f - 5000) ~/ 5,
    5935 => 2,
    final f when f >= 5955 && f <= 7115 => (f - 5950) ~/ 5,
    _ => null,
  };

  /// The band as it is usually written: `2.4 GHz`, `5 GHz` or `6 GHz`.
  String? get bandLabel => switch (frequencyMhz) {
    null => null,
    final f when f >= 2400 && f < 2500 => '2.4 GHz',
    final f when f >= 5150 && f < 5925 => '5 GHz',
    final f when f >= 5925 && f < 7125 => '6 GHz',
    _ => null,
  };
}
