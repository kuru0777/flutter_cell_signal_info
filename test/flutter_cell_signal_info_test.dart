import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('flutter_cell_signal_info');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void answer(Future<Object?> Function(MethodCall call) handler) =>
      messenger.setMockMethodCallHandler(channel, handler);

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('reads the network', () async {
    answer((call) async {
      expect(call.method, 'getCellularInfo');
      return {
        'operatorName': 'Test',
        'operatorCode': '00101',
        'networkType': 'LTE',
        'isRoaming': false,
        'cells': [
          {'technology': 'lte', 'connection': 'primary', 'dbm': -90},
        ],
      };
    });
    final info = await FlutterCellSignalInfo.getCellularInfo();
    expect(info.operatorName, 'Test');
    expect(info.servingCell!.dbm, -90);
  });

  test('gives null when no Wi-Fi is connected', () async {
    answer((_) async => null);
    expect(await FlutterCellSignalInfo.getWifiInfo(), isNull);
  });

  test('turns a platform error into a CellSignalException', () async {
    answer(
      (_) async => throw PlatformException(
        code: CellSignalException.permissionDenied,
        message: 'no',
      ),
    );
    await expectLater(
      FlutterCellSignalInfo.getCellularInfo(),
      throwsA(
        isA<CellSignalException>()
            .having((e) => e.code, 'code', 'PERMISSION_DENIED')
            .having((e) => e.message, 'message', 'no'),
      ),
    );
  });

  test('says so on a platform without an implementation', () async {
    await expectLater(
      FlutterCellSignalInfo.checkAccess(),
      throwsA(
        isA<CellSignalException>().having(
          (e) => e.code,
          'code',
          CellSignalException.unsupported,
        ),
      ),
    );
  });

  test('a watch goes on after an error', () async {
    var calls = 0;
    answer((_) async {
      calls++;
      if (calls == 1) {
        throw PlatformException(code: CellSignalException.locationOff);
      }
      return {'operatorName': 'read $calls', 'cells': <Object?>[]};
    });
    final events = <String>[];
    final done = Completer<void>();
    final sub =
        FlutterCellSignalInfo.watchCellularInfo(
          interval: const Duration(milliseconds: 5),
        ).listen((info) {
          events.add(info.operatorName!);
          if (events.length == 3) done.complete();
        }, onError: (Object e) => events.add((e as CellSignalException).code));
    await done.future;
    await sub.cancel();
    expect(events, ['LOCATION_OFF', 'read 2', 'read 3']);
  });

  test('a watch reads nothing while it is paused or cancelled', () async {
    var calls = 0;
    answer((_) async {
      calls++;
      return null;
    });
    final sub = FlutterCellSignalInfo.watchWifiInfo(
      interval: const Duration(milliseconds: 5),
    ).listen((_) {});
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(calls, greaterThan(1));

    sub.pause();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    final paused = calls;
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(calls, paused);

    sub.resume();
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(calls, greaterThan(paused));

    await sub.cancel();
    final cancelled = calls;
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(calls, cancelled);
  });

  test('delivers headings, and a missing compass as an exception', () async {
    const heading = EventChannel('flutter_cell_signal_info/heading');
    messenger.setMockStreamHandler(
      heading,
      MockStreamHandler.inline(
        onListen: (_, events) {
          events
            ..success({'degrees': 361.5, 'accuracyDegrees': null})
            ..error(code: CellSignalException.unsupported, message: 'none')
            ..endOfStream();
        },
      ),
    );
    final events = <Object>[];
    final done = Completer<void>();
    FlutterCellSignalInfo.headings.listen(
      (h) => events.add(h.degrees),
      onError: (Object e) => events.add((e as CellSignalException).code),
      onDone: done.complete,
    );
    await done.future;
    expect(events, [1.5, 'UNSUPPORTED']);
    messenger.setMockStreamHandler(heading, null);
  });
}
