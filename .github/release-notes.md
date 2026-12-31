A second build of the example app to try on a real phone. It brings back what the first one lacked, on real measurements:

* **Hunt:** the better direction in one turn, the same turn over the camera's picture, and a comparison of places. It follows the cell in use or any other cell in range.
* **Analysis:** what holds the connection back and what to try, the signal over time, and an export as CSV.
* **Cells:** a tap opens all details.

**Install:** uninstall the first test build, because it is signed with another key. Then download `cell-signal-info-0.2.0-beta.2.apk` on an Android 7.0 or later phone and open it. It asks for the location permission, because Android puts cell data behind it, and for the camera when you open the camera hunt. This build never reads your position, records nothing and does not have the internet permission.

This is a pre-release: it passed on Android 9 and 14 emulators. The camera and the compass together have not been tried on a real phone yet.

The package itself is not on pub.dev yet.
