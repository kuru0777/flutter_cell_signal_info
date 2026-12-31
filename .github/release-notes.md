A sixth build of the example app to try on a real phone. It looks like the fifth; the fixes are in the package below it:

* **Two SIMs:** the app shows the cell of the SIM that carries the data. Before, a stronger cell of the other SIM could take its place.
* **A rare crash:** when Android refuses a measurement, the app shows an error and no longer closes five seconds later.
* **Compass:** the sensor stops together with the app's screen.

**Please check on a phone with two SIMs:** does the Signal page name the operator you use for data?

**Install:** uninstall the earlier test build first, because it is signed with another key. Then download `cell-signal-info-0.2.0-beta.6.apk` on an Android 7.0 or later phone and open it. It asks for the location permission, because Android puts cell data behind it. It reads your position only while you search for a tower, and keeps it on the phone. The internet permission is only for asking GitHub once a day whether a newer build is out.

This is a pre-release: it passed on Android 9 and 14 emulators. The tower search has not been tried on real streets yet.

The package itself is not on pub.dev yet.
