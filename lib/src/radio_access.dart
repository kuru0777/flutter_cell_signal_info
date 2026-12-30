/// What stands between the app and the radio data, as Android reports it.
class RadioAccess {
  /// Creates an access report.
  const RadioAccess({
    required this.hasTelephony,
    required this.fineLocation,
    required this.phoneState,
    required this.locationOn,
  });

  /// Creates an access report from the platform's reply.
  factory RadioAccess.fromMap(Map<Object?, Object?> map) => RadioAccess(
    hasTelephony: map['hasTelephony'] == true,
    fineLocation: map['fineLocation'] == true,
    phoneState: map['phoneState'] == true,
    locationOn: map['locationOn'] == true,
  );

  /// Whether the device has a cellular radio at all.
  final bool hasTelephony;

  /// Whether `ACCESS_FINE_LOCATION` is granted. Cell data needs it, because
  /// cell identity gives away roughly where the phone is.
  final bool fineLocation;

  /// Whether `READ_PHONE_STATE` is granted. Optional: without it only
  /// `CellularInfo.networkType` is missing.
  final bool phoneState;

  /// Whether location is switched on in the phone's settings.
  final bool locationOn;

  /// Whether a cell read can succeed now.
  bool get canReadCells => hasTelephony && fineLocation && locationOn;
}
