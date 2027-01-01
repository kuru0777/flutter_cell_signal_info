![Three screens of the example app: an excellent signal on green, the measured directions over the camera's picture with a marker on the best one, and a comparison of places](doc/images/banner.png)

# flutter_cell_signal_info

[![pub package](https://img.shields.io/pub/v/flutter_cell_signal_info.svg)](https://pub.dev/packages/flutter_cell_signal_info)

Reads the mobile and Wi-Fi signal on Android: strength, LTE and 5G metrics, cell
identity, band, frequency and neighbouring cells.

**Every reading is measured, or computed from a measurement with a published
formula.** What the phone does not report is `null`, never filled in or simulated.
The one estimate, `TowerSearch`, is a tool of its own and says how sure it is.

Android only. iOS gives apps no access to these readings.

## Install

```sh
flutter pub add flutter_cell_signal_info
```

It needs Flutter 3.44 and Android 7.0 (API 24) or later, and has no dependencies
besides Flutter.

## Read the signal

```dart
import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';

final info = await FlutterCellSignalInfo.getCellularInfo();
final cell = info.servingCell;

print(info.operatorName);         // the operator
print(cell?.technology.label);    // LTE
print(cell?.dbm);                 // -91
print(cell?.bandLabel);           // B3
print(cell?.frequencyMhz);        // 1815.0
print(info.neighbors.length);     // 4
```

To follow it, listen to `watchCellularInfo()`. It keeps going after an error, so
the reading appears by itself once the person allows it.

```dart
final sub = FlutterCellSignalInfo.watchCellularInfo().listen(
  (info) => print(info.servingCell?.dbm),
  onError: (Object e) => print((e as CellSignalException).code),
);
```

## Permissions

The plugin adds these to your manifest. It never asks for them itself; use a
package such as [permission_handler](https://pub.dev/packages/permission_handler).

| Permission | Needed for |
|---|---|
| `ACCESS_FINE_LOCATION` | Cells, and the name of the Wi-Fi network |
| `READ_PHONE_STATE` | Optional: only `CellularInfo.networkType` |
| `ACCESS_WIFI_STATE` | Wi-Fi. Granted at install |

Location also has to be switched on in the phone's settings. Android hides cell
data otherwise, even from an app that has the permission.

`checkAccess()` tells you which of these is missing. A read that can't succeed
throws a `CellSignalException`:

| `code` | Meaning |
|---|---|
| `PERMISSION_DENIED` | `ACCESS_FINE_LOCATION` is not granted |
| `LOCATION_OFF` | Location is switched off in the settings |
| `UNSUPPORTED` | The device has no cellular radio, or no compass |
| `READ_FAILED` | Something else; see `message` |

> **Treat a cell ID like a location.** Public databases turn it into a place. This
> plugin opens no network connection, reads no position and writes nothing to the
> log. What your app does with the values is up to you, and Google Play asks you
> to declare it.

## What you get

| Value | Where it comes from |
|---|---|
| `dbm`, `rsrp`, `rsrq`, `sinr`, `rssi` | The modem, through `CellSignalStrength` |
| `level` | Android's own 0 to 4 rating, the one in the status bar |
| `mcc`, `mnc`, `areaCode`, `cellId`, `physicalCellId`, `channel` | The modem, through `CellIdentity` |
| `frequencyMhz` | `channel`, with the 3GPP formula for LTE, NR, WCDMA or GSM |
| `band` | `channel` on LTE, Android's list otherwise |
| `distance` | The modem's timing advance, where it reports one |
| `WifiInfo` | `WifiManager` and its last scan |
| `headings` | Android's rotation vector sensor |

What to expect on real phones:

* Neighbours usually have a strength and a channel but no `cellId`.
* Many phones never report `sinr`, `timingAdvance` or `bandwidthKhz`.
* On 5G that is anchored on LTE, `networkType` says `LTE`. The 5G carrier shows up
  as a `secondary` cell on phones that report it.
* With two SIMs, `operatorName`, `networkType` and `servingCell` are those of the SIM
  that carries the data. `cells` holds the cells of both.
* Android limits how often the modem measures. Compare `measuredAt` to tell a new
  measurement from a repeated one.

Tested on emulators with Android 9 and 14, and on one phone on LTE. 5G, GSM and WCDMA
follow Android's documentation and have not been tried on a real network yet. Reports
are welcome.

## Which way is the tower?

Android has no API for that, and one spot can't tell: a phone measures how strong a
cell is, not from which side it comes. This package offers three things that are real:

**The better direction to face.** `TurnSurvey` compares the signal measured in
twelve directions while the person turns around once. It gives a clear answer only
when the difference is larger than the noise.

```dart
final survey = TurnSurvey();

// For each new reading, with the latest heading:
survey.add(
  headingDegrees: heading.degrees,
  dbm: cell.dbm!,
  measuredAt: cell.measuredAt,
);

final result = survey.result; // null until the turn is complete
if (result != null && result.isClear) {
  print('Face ${result.best.centerDegrees}°');
}
```

The body, the walls and reflections all shape the result. It says where this phone
hears best on this spot, not where the tower stands. Don't aim an antenna with it.

**The likely place of the tower.** `TowerSearch` takes readings from many places, as
the person walks or drives around, and works out where the tower probably stands from
how the strength changes. Your app supplies the positions, for example from
[geolocator](https://pub.dev/packages/geolocator); the plugin never reads them.

```dart
final search = TowerSearch(cell);

// For each new reading, with the position at that moment:
search.add(cell, latitude: position.latitude, longitude: position.longitude);

final estimate = search.estimate(); // null until there is enough to go by
if (estimate != null) {
  print('${estimate.latitude}, ${estimate.longitude}');
  print('within ${estimate.halfRadiusMeters.round()} m with an even chance');
  print('within ${estimate.radiusMeters.round()} m most likely');
}
```

It is an estimate, from 3GPP's urban path loss model and, where the modem reports it,
the timing advance. In simulated walks through a street grid, with powers, antennas and
buildings that the search did not know, half of the results were within about 280 m
after 2 km, and within about 50 m with timing advance. The larger circle held the tower in
more than four of five walks. Real streets can be worse, and small indoor cells break the
model.

If a cell database has the tower, `search.expectNear(TowerEstimate.recorded(...))`
starts the search from there.

**The key to look the cell up.** `CellReading.globalId` gives
`mcc-mnc-area-cell`, which databases such as [OpenCelliD](https://opencellid.org)
are searched by. Their positions are estimates from many phones, they have their
own terms, and the request tells them roughly where the phone is. That choice
belongs in your app, so the plugin doesn't make it.

## What is wrong with the signal?

`SignalLog` remembers the measurements, and `SignalFinding` looks for what holds
the connection back.

```dart
final log = SignalLog();
FlutterCellSignalInfo.watchCellularInfo().listen((info) {
  log.add(info);
  print(SignalFinding.of(info, log)); // [weakPower, highBand]
});

print(log.summary()?.mean);        // -97.4
print(log.summary()?.cellChanges); // 2
print(log.toCsv());                // or toJson()
```

| Finding | The rule |
|---|---|
| `weakPower` | RSRP below -105 dBm; on 2G and 3G, one bar or none |
| `interference` | Enough power, but SINR below 5 dB, or RSRQ below -15 dB without one |
| `cellEdge` | A second cell on the same channel, at most 3 dB weaker |
| `highBand` | Weak, and above 2 GHz |
| `oldNetwork` | On 2G or 3G |
| `hopping` | Three changes of cell in five minutes |
| `unsteady` | A standard deviation above 5 dB in the last minute |
| `roaming` | Android says so |

They are rules of thumb over measured values, not a prediction of speed.

## Example app

[`example/`](https://github.com/kuru0777/flutter_cell_signal_info/tree/main/example)
is a complete signal meter in English and Turkish. The colour of the screen follows
the signal, so you can walk around and see it change from the corner of your eye. It
hunts for the better direction, also through the camera, compares places, searches for
the tower, explains what is wrong and exports the log. Without a SIM it runs on demo
data, and says so. The pictures here are drawn from that demo.

Once a day the app asks GitHub for its newest release. That is its only connection.

```sh
cd example
flutter run
```

## Help

Found a phone that reports something odd? Open an
[issue](https://github.com/kuru0777/flutter_cell_signal_info/issues) with the model,
the Android version and the values. Leave out `cellId` and `areaCode`, because they
give away where you are.

## License

Apache-2.0, see [LICENSE](LICENSE). The example app bundles the
[Archivo](https://github.com/Omnibus-Type/Archivo) typeface (OFL 1.1) and
[Phosphor](https://phosphoricons.com) icons (MIT).
