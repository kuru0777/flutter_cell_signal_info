import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';
import 'package:flutter_test/flutter_test.dart';

/// Turns once and measures [dbmAt] each heading, [samples] times per slice.
void turn(
  TurnSurvey survey,
  int Function(double degrees, int sample) dbmAt, {
  int samples = 3,
}) {
  for (final sector in survey.sectors) {
    for (var i = 0; i < samples; i++) {
      survey.add(
        headingDegrees: sector.centerDegrees,
        dbm: dbmAt(sector.centerDegrees, i),
      );
    }
  }
}

void main() {
  test('sorts headings into slices that are centred on north', () {
    final survey = TurnSurvey();
    expect(survey.sectorAt(0).index, 0);
    expect(survey.sectorAt(14).index, 0);
    expect(survey.sectorAt(16).index, 1);
    expect(survey.sectorAt(346).index, 0);
    expect(survey.sectorAt(344).index, 11);
    expect(survey.sectorAt(-30).index, 11);
    expect(survey.sectorAt(390).index, 1);
  });

  test('knows the short way to a slice', () {
    final survey = TurnSurvey(sectorCount: 8);
    expect(survey.sectors[2].turnFrom(80), 10);
    expect(survey.sectors[0].turnFrom(350), 10);
    expect(survey.sectors[7].turnFrom(10), -55);
    expect(survey.sectors[4].turnFrom(0), 180);
  });

  test('has no result until every slice is measured', () {
    final survey = TurnSurvey();
    expect(survey.progress, 0);
    turn(survey, (_, _) => -90, samples: 2);
    expect(survey.progress, closeTo(2 / 3, 0.001));
    expect(survey.result, isNull);
    turn(survey, (_, _) => -90, samples: 1);
    expect(survey.progress, 1);
    expect(survey.result, isNotNull);
  });

  test('names the direction that was clearly stronger', () {
    final survey = TurnSurvey();
    turn(survey, (degrees, i) => (degrees == 120 ? -80 : -95) + i % 2);
    final result = survey.result!;
    expect(result.isClear, isTrue);
    expect(result.best.centerDegrees, 120);
    expect(result.advantageDb, closeTo(13.75, 0.01));
  });

  test('claims nothing when the signal is the same all around', () {
    final survey = TurnSurvey();
    turn(survey, (degrees, _) => degrees == 60 ? -89 : -90);
    expect(survey.result!.isClear, isFalse);
  });

  test('claims nothing when the lead is inside the scatter', () {
    final survey = TurnSurvey();
    // One slice averages 5 dB more, but single readings swing by 20 dB.
    turn(survey, (degrees, i) {
      final swing = const [-10, 0, 10][i];
      return (degrees == 60 ? -85 : -90) + swing;
    });
    final result = survey.result!;
    expect(result.advantageDb, greaterThan(3));
    expect(result.isClear, isFalse);
  });

  test('drops a measurement that Android repeats', () {
    final survey = TurnSurvey();
    final at = DateTime(2026);
    expect(survey.add(headingDegrees: 0, dbm: -90, measuredAt: at), isTrue);
    expect(survey.add(headingDegrees: 30, dbm: -90, measuredAt: at), isFalse);
    expect(survey.sectorAt(30).count, 0);
    final later = at.add(const Duration(seconds: 1));
    expect(survey.add(headingDegrees: 30, dbm: -90, measuredAt: later), isTrue);
  });

  test('is never clear once the phone changed cells', () {
    final survey = TurnSurvey();
    survey.add(headingDegrees: 0, dbm: -90, cell: 'a');
    expect(survey.cellChanged, isFalse);
    survey.add(headingDegrees: 0, dbm: -90, cell: 'b');
    expect(survey.cellChanged, isTrue);
    turn(survey, (degrees, _) => degrees == 120 ? -70 : -95);
    expect(survey.result!.isClear, isFalse);
  });
}
