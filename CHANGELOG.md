## 0.2.1

* The README shows the version on pub.dev.
* Published from GitHub, with the same line ends on every system. The code is that
  of 0.2.0.

## 0.2.0

The first version meant for pub.dev. The API is new: it returns only what
Android measures, and everything that was simulated is gone.

**Removed, because it was made up**

* `TowerBearing.bearing`, `getStrongestTowerBearing()`, `startTowerHunting()`,
  `measureSignalAtBearing()` and the AR navigation. The tower direction came from
  the position of the cell in a list plus a random number. Android has no API for
  it.
* `analyzeRFEnvironment()`, `getOptimizationReport()` and
  `exportAnalysisData()`. Their noise, interference and signal pattern were random
  numbers. `SignalFinding` and `SignalLog` do this job with measured values.
* Distance from signal strength. It took the received power for the path loss, so
  the result had no relation to the real distance.
* `calibrateARSensors()`, which returned constants.
* `latitude` and `longitude`, and the GPS listener behind them. The plugin no
  longer reads the position.

**Corrected**

* `cellId` was a hash of a text. It is now the real CI, NCI or CID.
* The serving cell was the first one in the list. It is now the one the phone is
  registered on.
* On Android 10 and later a read repeated an old measurement. It now asks the
  modem for a new one.
* A frequency or a band was a fixed value when unknown, and Wi-Fi security was
  always "WPA2". Both are now read, and `null` when Android does not say.
* Missing LTE values came through as 0 or 2147483647. They are now `null`.
* Readings were written to the device log. Nothing is logged any more.
* With two SIMs the serving cell could be the other SIM's. It is now the one of the
  SIM that carries the data.

**Added**

* 5G cells (`CellTechnology.nr`), secondary cells and neighbours, in
  `CellularInfo.cells`.
* `frequencyMhz` and `bandLabel`, computed from the channel number with the 3GPP
  formulas.
* `CellReading.distance`, from the modem's timing advance.
* `TurnSurvey`, which finds the better direction to face from real measurements
  taken during one turn.
* `SignalLog`, which keeps the measurements, sums them up and exports CSV and JSON.
* `TowerSearch`, which works out where a tower probably stands from readings in many
  places, with a circle that says how sure it is. A record from a cell database can
  give it a start.
* `SignalFinding`, which names what holds the connection back.
* `CellReading.airId`, to follow one cell from read to read.
* `headings`, a compass that works flat and upright.
* `checkAccess()`, and the error codes `LOCATION_OFF` and `UNSUPPORTED`.
* A new example app with a signal meter, the cells in range, a hunt for the better
  direction (also over the camera's picture) or place, an analysis and an export.

**Requirements**

* Flutter 3.44, Dart 3.12, and Android 7.0 (API 24).
* Uses built-in Kotlin, for Android Gradle Plugin 9.
* `READ_PHONE_STATE` is now optional.

## 0.1.0

* Removed the unused runtime dependencies.
* `CellSignalException` replaces thrown strings.
* Marked the simulated values in the documentation.

## 0.0.1

* First version, on GitHub only.
