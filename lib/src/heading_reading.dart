/// Which way the phone points.
class HeadingReading {
  /// Creates a reading.
  const HeadingReading({required this.degrees, this.accuracyDegrees});

  /// Creates a reading from the platform's event.
  factory HeadingReading.fromMap(Map<Object?, Object?> map) => HeadingReading(
    degrees: (map['degrees']! as num).toDouble() % 360,
    accuracyDegrees: (map['accuracyDegrees'] as num?)?.toDouble(),
  );

  /// Degrees clockwise from magnetic north, 0 up to but not including 360.
  ///
  /// It is the direction of the top edge when the phone lies flat and of the
  /// back camera when it stands upright, and moves smoothly between the two.
  final double degrees;

  /// How far off [degrees] may be, as Android's sensor fusion estimates it.
  /// `null` when the sensor gives no estimate.
  final double? accuracyDegrees;
}
