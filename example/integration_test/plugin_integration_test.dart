import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// Runs against the real Android side, on a phone or an emulator:
///
///     flutter test integration_test
///
/// It holds with and without the permissions, and with and without a SIM.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('cell reads match what the access report promises', (_) async {
    final access = await FlutterCellSignalInfo.checkAccess();
    // Kept in the log, because CI is where this mostly runs.
    // ignore: avoid_print
    print(
      'ACCESS telephony=${access.hasTelephony} location=${access.fineLocation} '
      'phone=${access.phoneState} on=${access.locationOn}',
    );
    if (!access.canReadCells) {
      await expectLater(
        FlutterCellSignalInfo.getCellularInfo(),
        throwsA(
          isA<CellSignalException>().having(
            (e) => e.code,
            'code',
            !access.hasTelephony
                ? CellSignalException.unsupported
                : !access.fineLocation
                ? CellSignalException.permissionDenied
                : CellSignalException.locationOff,
          ),
        ),
      );
      return;
    }

    final info = await FlutterCellSignalInfo.getCellularInfo();
    // ignore: avoid_print
    print('CELLS type=${info.networkType} ${info.cells}');
    for (final cell in info.cells) {
      final dbm = cell.dbm;
      if (dbm != null) expect(dbm, inInclusiveRange(-160, -1));
      final measuredAt = cell.measuredAt;
      if (measuredAt != null) {
        final age = DateTime.now().difference(measuredAt);
        expect(age.inMinutes.abs(), lessThan(24 * 60), reason: '$measuredAt');
      }
      // Android's "not available" must never come through as a number.
      for (final value in [
        cell.cellId,
        cell.areaCode,
        cell.physicalCellId,
        cell.channel,
        cell.rsrp,
        cell.rsrq,
        cell.timingAdvance,
      ]) {
        expect(value, isNot(0x7FFFFFFF));
        expect(value, isNot(0x7FFFFFFFFFFFFFFF));
      }
    }
  });

  testWidgets('a watch delivers more than once', (_) async {
    if (!(await FlutterCellSignalInfo.checkAccess()).canReadCells) return;
    final reads = await FlutterCellSignalInfo.watchCellularInfo(
      interval: const Duration(milliseconds: 200),
    ).take(3).toList();
    expect(reads, hasLength(3));
  });

  testWidgets('Wi-Fi reads work with or without a network', (_) async {
    final wifi = await FlutterCellSignalInfo.getWifiInfo();
    // ignore: avoid_print
    print(
      'WIFI ${wifi?.ssid} ${wifi?.rssi} ${wifi?.frequencyMhz} '
      '${wifi?.security} ${wifi?.channelWidthMhz}',
    );
    if (wifi == null) return;
    expect(wifi.ssid, isNot(contains('"')));
    expect(wifi.ssid, isNot('<unknown ssid>'));
    expect(wifi.bssid, isNot('02:00:00:00:00:00'));
  });

  testWidgets('headings arrive, or the lack of a compass is said', (_) async {
    try {
      // Each round switches the sensor on and off again.
      for (var round = 0; round < 20; round++) {
        final heading = await FlutterCellSignalInfo.headings.first.timeout(
          const Duration(seconds: 5),
        );
        expect(heading.degrees, inInclusiveRange(0, 360));
        // ignore: avoid_print
        if (round == 0) print('HEADING ${heading.degrees}');
      }
    } on CellSignalException catch (error) {
      expect(error.code, CellSignalException.unsupported);
    }
  });
}
