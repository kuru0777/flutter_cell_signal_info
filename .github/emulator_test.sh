#!/usr/bin/env bash
# Runs the plugin on an emulator, first without permissions and then with them,
# and takes a picture of the example app.
set -euxo pipefail

app=com.kuru0777.cell_signal_info_example
apk=build/app/outputs/flutter-apk/app-debug.apk
mkdir -p emulator-out
cd example

flutter test integration_test --reporter expanded 2>&1 | tee ../emulator-out/without-permissions.txt

# -g grants every permission in the manifest, and a reinstall keeps them.
adb install -r -g "$apk"
adb shell settings put secure location_mode 3
flutter test integration_test --reporter expanded 2>&1 | tee ../emulator-out/with-permissions.txt
grep -q 'ACCESS telephony=true location=true phone=true on=true' ../emulator-out/with-permissions.txt

# The app by itself, without a test around it.
adb install -r -g "$apk"
adb shell input keyevent KEYCODE_WAKEUP
adb shell wm dismiss-keyguard
adb logcat -c
adb shell am start -n "$app/.MainActivity"
sleep 25
adb exec-out screencap -p > ../emulator-out/signal.png
adb logcat -d > ../emulator-out/logcat.txt
grep -E "Displayed .*$app" ../emulator-out/logcat.txt
adb shell dumpsys activity activities | grep -E "ResumedActivity" | grep "$app"
if grep -E "FATAL EXCEPTION|E/flutter|E flutter" ../emulator-out/logcat.txt; then
  exit 1
fi
