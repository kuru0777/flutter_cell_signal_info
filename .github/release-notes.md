A third build of the example app to try on a real phone. New in this one:

* **Hunt, Tower:** walk or drive around and turn a few corners. The app works out where the tower probably stands, shows it on a plain map with how sure it is, and marks it in the camera hunt. It is an estimate: in simulated walks half of the results were within about 280 m after 2 km, and it has not been tried on real streets yet.

Also in it, as in the second build: the better direction, the same turn over the camera's picture, a comparison of places, the analysis with an export as CSV, and all details of a cell.

**Install:** uninstall the earlier test build first, because it is signed with another key. Then download `cell-signal-info-0.2.0-beta.3.apk` on an Android 7.0 or later phone and open it. It asks for the location permission, because Android puts cell data behind it. It reads your position only while you search for a tower, and keeps it on the phone. It does not have the internet permission.

This is a pre-release: it passed on Android 9 and 14 emulators.

The package itself is not on pub.dev yet.
