# Cell Signal Info, the example app

A signal meter that shows what `flutter_cell_signal_info` can read.

* **Signal:** the serving cell. The screen takes the colour of the signal level.
* **Cells:** everything the modem hears. The taller a band, the stronger the cell.
* **Turn:** one turn on the spot that finds the better direction to face.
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
