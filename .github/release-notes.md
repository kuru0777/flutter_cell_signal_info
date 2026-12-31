A fourth build of the example app to try on a real phone. New in this one:

* **Tower records:** under Hunt, Tower, choose the country file from [OpenCelliD](https://opencellid.org/downloads.php) (free account, number 286 for Turkey). If the current tower is in it, its recorded place shows at once, and walking narrows it down. The lookup runs on the phone, so your cell number is not sent anywhere.
* **Update notice:** once a day the app asks GitHub whether a newer build is out and tells you. This is why it now has the internet permission, and that is its only use.

**Install:** uninstall the earlier test build first, because it is signed with another key. Then download `cell-signal-info-0.2.0-beta.4.apk` on an Android 7.0 or later phone and open it. It asks for the location permission, because Android puts cell data behind it. It reads your position only while you search for a tower, and keeps it on the phone.

This is a pre-release: it passed on Android 9 and 14 emulators. It has not been tried with a real country file or on real streets yet.

The package itself is not on pub.dev yet.
