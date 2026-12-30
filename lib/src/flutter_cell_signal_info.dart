import 'dart:async';

import 'package:flutter/services.dart';

import 'cell_signal_exception.dart';
import 'cellular_info.dart';
import 'heading_reading.dart';
import 'radio_access.dart';
import 'wifi_info.dart';

/// Reads the phone's radios. Android only.
///
/// Every method throws a [CellSignalException] when a read fails, and the
/// streams deliver it as an error and carry on, so that a stream recovers by
/// itself once the person grants the permission or switches location on.
abstract final class FlutterCellSignalInfo {
  static const MethodChannel _channel = MethodChannel(
    'flutter_cell_signal_info',
  );
  static const EventChannel _headingChannel = EventChannel(
    'flutter_cell_signal_info/heading',
  );

  /// What the app may read right now. Needs no permission and asks for none.
  static Future<RadioAccess> checkAccess() async =>
      RadioAccess.fromMap((await _invoke('checkAccess'))!);

  /// The mobile network and every cell the phone can hear.
  ///
  /// Asks the modem for a new measurement on Android 10 and later. Android
  /// limits how often it takes one, so a read can return the previous one
  /// again; compare `CellReading.measuredAt` to tell.
  ///
  /// Needs `ACCESS_FINE_LOCATION`, and location switched on. Throws a
  /// [CellSignalException] with [CellSignalException.permissionDenied],
  /// [CellSignalException.locationOff] or [CellSignalException.unsupported].
  static Future<CellularInfo> getCellularInfo() async =>
      CellularInfo.fromMap((await _invoke('getCellularInfo'))!);

  /// The connected Wi-Fi network, or `null` when there is none.
  ///
  /// Works without a permission, but then the name and address are `null`.
  static Future<WifiInfo?> getWifiInfo() async {
    final map = await _invoke('getWifiInfo');
    return map == null ? null : WifiInfo.fromMap(map);
  }

  /// [getCellularInfo], repeated: one read at once and the next one [interval]
  /// after each has finished.
  ///
  /// Reading stops while nobody listens. Each call returns its own
  /// single-subscription stream.
  static Stream<CellularInfo> watchCellularInfo({
    Duration interval = const Duration(seconds: 2),
  }) => _poll(getCellularInfo, interval);

  /// [getWifiInfo], repeated in the same way as [watchCellularInfo].
  static Stream<WifiInfo?> watchWifiInfo({
    Duration interval = const Duration(seconds: 2),
  }) => _poll(getWifiInfo, interval);

  /// Which way the phone points, about fifteen times a second.
  ///
  /// The sensor runs only while something listens. Needs no permission. On a
  /// device without a compass the stream gives one [CellSignalException] with
  /// [CellSignalException.unsupported].
  static final Stream<HeadingReading> headings = _headingChannel
      .receiveBroadcastStream()
      .map((event) => HeadingReading.fromMap(event as Map<Object?, Object?>))
      .handleError(
        (Object error) => throw _translate(error as PlatformException),
        test: (error) => error is PlatformException,
      );

  static Future<Map<Object?, Object?>?> _invoke(String method) async {
    try {
      return await _channel.invokeMapMethod<Object?, Object?>(method);
    } on PlatformException catch (error) {
      throw _translate(error);
    } on MissingPluginException {
      throw const CellSignalException(
        CellSignalException.unsupported,
        'flutter_cell_signal_info runs on Android only',
      );
    }
  }

  static CellSignalException _translate(PlatformException error) =>
      CellSignalException(error.code, error.message ?? 'The read failed');

  static Stream<T> _poll<T>(Future<T> Function() read, Duration interval) {
    late final StreamController<T> controller;
    Timer? timer;
    var running = false;

    Future<void> tick() async {
      if (running) return;
      running = true;
      try {
        final value = await read();
        if (controller.hasListener && !controller.isPaused) {
          controller.add(value);
        }
      } on CellSignalException catch (error, stack) {
        if (controller.hasListener && !controller.isPaused) {
          controller.addError(error, stack);
        }
      } finally {
        running = false;
      }
      if (controller.hasListener && !controller.isPaused) {
        timer = Timer(interval, tick);
      }
    }

    controller = StreamController<T>(
      onListen: tick,
      onResume: tick,
      onPause: () => timer?.cancel(),
      onCancel: () => timer?.cancel(),
    );
    return controller.stream;
  }
}
