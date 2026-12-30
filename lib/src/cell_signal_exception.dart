/// Thrown when Android refuses a read or the read fails.
///
/// Branch on [code] rather than on [message]: the message is for a log, and its
/// wording can change.
class CellSignalException implements Exception {
  /// Creates an exception with a [code] and a readable [message].
  const CellSignalException(this.code, this.message);

  /// `ACCESS_FINE_LOCATION` has not been granted.
  static const String permissionDenied = 'PERMISSION_DENIED';

  /// Location is switched off in the phone's settings. Android then hides cell
  /// data from every app, whatever its permissions.
  static const String locationOff = 'LOCATION_OFF';

  /// The device has no telephony radio, or no compass for a heading read.
  static const String unsupported = 'UNSUPPORTED';

  /// The platform call failed for another reason; see [message].
  static const String readFailed = 'READ_FAILED';

  /// What kind of failure this is: one of the constants on this class.
  final String code;

  /// What went wrong, for a log.
  final String message;

  @override
  String toString() => 'CellSignalException($code): $message';
}
