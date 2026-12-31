import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';

import 'radio_model.dart';

/// The signal as it was measured in one place.
class Spot {
  Spot({required this.number, required this.cell, required this.meanDbm});

  /// Counts up from 1, and names the spot until the person does.
  final int number;
  String? name;

  /// The last reading that was taken there.
  final CellReading cell;
  final double meanDbm;
}

/// The hunt for a better direction or a better place, on one cell or on
/// whichever the phone uses.
class HuntModel extends ChangeNotifier {
  HuntModel(this.radio) {
    radio.addListener(_onRadio);
    _onRadio();
  }

  /// One slice for each point of the compass that the app has a name for. More
  /// would only take longer: a modem measures every few seconds.
  static const slices = 8;
  static const spotReadings = 5;

  final RadioModel radio;

  StreamSubscription<HeadingReading>? _headings;
  bool _watching = false;
  HeadingReading? heading;
  bool noCompass = false;

  TurnSurvey survey = _newSurvey();
  bool turning = false;

  /// The cell to follow, or `null` for the one in use.
  CellReading? target;

  /// The newest reading of the followed cell, or `null` when the last read did
  /// not hold it.
  CellReading? live;

  final List<Spot> spots = [];
  int _spotCount = 0;
  List<int>? _spotDbm;

  CellularInfo? _lastRead;
  DateTime? _lastMeasuredAt;

  static TurnSurvey _newSurvey() => TurnSurvey(sectorCount: slices);

  bool get measuringSpot => _spotDbm != null;
  int get spotProgress => _spotDbm?.length ?? 0;

  /// The slice in front of the phone.
  SurveySector? get facing =>
      heading == null ? null : survey.sectorAt(heading!.degrees);

  int get turnReadings =>
      survey.sectors.fold(0, (sum, s) => sum + s.count.clamp(0, turnPerSlice));
  int get turnPerSlice => survey.samplesPerSector;
  int get turnTotal => slices * turnPerSlice;

  /// Starts the compass. It runs only while a screen shows it.
  void watchHeading() {
    _watching = true;
    _headings ??= radio.source.headings().listen(
      (value) {
        heading = value;
        notifyListeners();
      },
      onError: (Object _) {
        noCompass = true;
        notifyListeners();
      },
    );
  }

  void unwatchHeading() {
    _watching = false;
    sleep();
  }

  /// Stops the compass while the app is out of sight.
  void sleep() {
    unawaited(_headings?.cancel());
    _headings = null;
    heading = null;
    turning = false;
  }

  /// Starts it again if a screen still wants it.
  void wake() {
    if (_watching) watchHeading();
  }

  void follow(CellReading? cell) {
    target = cell;
    stopTurn();
    survey = _newSurvey();
    _spotDbm = null;
    _lastRead = null;
    _lastMeasuredAt = null;
    _onRadio();
    notifyListeners();
  }

  void startTurn() {
    survey = _newSurvey();
    turning = true;
    notifyListeners();
  }

  void stopTurn() {
    turning = false;
    notifyListeners();
  }

  void measureSpot() {
    _spotDbm = [];
    notifyListeners();
  }

  void cancelSpot() {
    _spotDbm = null;
    notifyListeners();
  }

  void rename(Spot spot, String name) {
    spot.name = name.trim().isEmpty ? null : name.trim();
    notifyListeners();
  }

  void remove(Spot spot) {
    spots.remove(spot);
    notifyListeners();
  }

  /// Drops everything, after the radio got another source.
  void reset() {
    sleep();
    noCompass = false;
    spots.clear();
    _spotCount = 0;
    live = null;
    follow(null);
    wake();
  }

  void _onRadio() {
    final info = radio.cellular;
    // The model also speaks up for Wi-Fi; only a new cellular read counts.
    if (identical(info, _lastRead)) return;
    _lastRead = info;
    final wanted = target?.airId;
    final cell = wanted == null
        ? info?.servingCell
        : info?.cells.where((cell) => cell.airId == wanted).firstOrNull;
    live = cell;
    final dbm = cell?.dbm;
    if (cell == null || dbm == null) return notifyListeners();
    // Android repeats old measurements, and a repeat proves nothing new.
    if (cell.measuredAt != null && cell.measuredAt == _lastMeasuredAt) return;
    _lastMeasuredAt = cell.measuredAt;
    if (turning) _addToTurn(cell, dbm);
    if (measuringSpot) _addToSpot(cell, dbm);
    notifyListeners();
  }

  void _addToTurn(CellReading cell, int dbm) {
    final slice = facing;
    if (slice == null) return;
    survey.add(
      headingDegrees: heading!.degrees,
      dbm: dbm,
      measuredAt: cell.measuredAt,
      cell: cell.airId,
    );
    // Felt in the hand, because the eyes are on the way.
    // A turn that changed cells can't end in an answer, so it ends at once.
    if (survey.result != null || survey.cellChanged) {
      turning = false;
      unawaited(HapticFeedback.heavyImpact());
    } else if (slice.count == turnPerSlice) {
      unawaited(HapticFeedback.mediumImpact());
    }
  }

  void _addToSpot(CellReading cell, int dbm) {
    final readings = _spotDbm!..add(dbm);
    if (readings.length < spotReadings) return;
    _spotDbm = null;
    spots
      ..add(
        Spot(
          number: ++_spotCount,
          cell: cell,
          meanDbm: readings.reduce((a, b) => a + b) / readings.length,
        ),
      )
      // The dBm of a 2G cell and a 4G cell are different things, so the newer
      // network goes first and strength decides within it.
      ..sort((a, b) {
        final byAge = b.cell.technology.generation.compareTo(
          a.cell.technology.generation,
        );
        return byAge != 0 ? byAge : b.meanDbm.compareTo(a.meanDbm);
      });
    unawaited(HapticFeedback.heavyImpact());
  }

  bool _disposed = false;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    radio.removeListener(_onRadio);
    unawaited(_headings?.cancel());
    super.dispose();
  }
}
