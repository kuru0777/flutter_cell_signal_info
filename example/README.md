# Cell Signal Info, the example app

A signal meter that shows what `flutter_cell_signal_info` can read.

* **Signal:** the serving cell. The screen takes the colour of the signal level.
* **Cells:** everything the modem hears. The taller a band, the stronger the cell.
* **Hunt:** four ways to look for signal, on the cell in use or on any other: one
  turn on the spot that finds the better direction, the same turn over the camera's
  picture, a comparison of places, and a search for the tower itself while you walk
  or drive. Only that search reads the position, and only while it runs.
* **Analysis:** what holds the connection back and what to try, the signal over
  time, the cells it used, and an export as CSV.
* **Wi-Fi:** the connected network.

```sh
flutter run
```

Tests, and the pictures in the main README:

```sh
flutter test
flutter test integration_test   # on a phone or an emulator
flutter test --run-skipped -t pictures --update-goldens
```

`lib/src/radio_source.dart` is the place to see the plugin being called.

Fonts and icons are in `fonts/`, with their licences: Archivo (OFL 1.1) and
Phosphor (MIT), both cut down to the glyphs in use.
