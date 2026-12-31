A fifth build of the example app to try on a real phone. New in this one, all under Hunt, Tower:

* **Not on record:** when the current tower is not in your [OpenCelliD](https://opencellid.org/downloads.php) file, the screen says so, and how many cells of your network the file has.
* **Towers around you:** while you search, the map shows the recorded towers of the same network nearby, and eight blocks fill up as you measure in new places.
* **Broken downloads:** a file that breaks off in the middle is refused. The fourth build read it as a shorter file, so choose your file again in this one.

**Install:** uninstall the earlier test build first, because it is signed with another key. Then download `cell-signal-info-0.2.0-beta.5.apk` on an Android 7.0 or later phone and open it. It asks for the location permission, because Android puts cell data behind it. It reads your position only while you search for a tower, and keeps it on the phone. The internet permission is only for asking GitHub once a day whether a newer build is out.

This is a pre-release: it passed on Android 9 and 14 emulators. The tower search has not been tried on real streets yet.

The package itself is not on pub.dev yet.
