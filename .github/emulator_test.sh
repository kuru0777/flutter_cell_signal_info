#!/usr/bin/env bash
# Runs the plugin and the example app on an emulator, first without permissions
# and then with them, and takes a picture of the app.
set -euxo pipefail

app=com.kuru0777.cell_signal_info_example
mkdir -p emulator-out
cd example

# Built here and not only in the step before, because the emulator action has its
# own debug key. "flutter test" builds over the file, so the app gets a copy.
flutter build apk --debug
apk="$RUNNER_TEMP/example.apk"
cp build/app/outputs/flutter-apk/app-debug.apk "$apk"

# An emulator can stop answering. Say what it was doing instead of waiting on.
run() {
  local out="../emulator-out/$1.txt"
  shift
  if ! timeout 300 flutter test "$@" --reporter expanded 2>&1 | tee "$out"; then
    timeout 20 adb logcat -d -t 400 || echo "adb does not answer either"
    timeout 20 adb shell dumpsys activity processes | grep -iE "ANR|notResponding|$app" | head -20 || true
    exit 1
  fi
}

# -g grants every permission in the manifest. An install now and then never
# returns on an emulator, and works the second time.
install() {
  timeout 90 adb install -r -g "$apk" || {
    adb kill-server
    timeout 60 adb wait-for-device
    timeout 90 adb install -r -g "$apk"
  }
}

run without-permissions integration_test

for name in plugin_integration_test app_test; do
  # The test's own install keeps the permissions, but a finished test uninstalls
  # the app, so this comes before each.
  install
  adb shell settings put secure location_mode 3
  run "$name" "integration_test/$name.dart"
done
grep -q 'ACCESS telephony=true location=true phone=true on=true' ../emulator-out/plugin_integration_test.txt
grep -q '^SCREEN' ../emulator-out/app_test.txt

# The app by itself, without a test around it.
install
adb logcat -c
adb shell am start -n "$app/.MainActivity"
sleep 25
adb exec-out screencap -p > ../emulator-out/signal.png
adb logcat -d > ../emulator-out/logcat.txt
grep "Displayed $app" ../emulator-out/logcat.txt
if grep -E "FATAL EXCEPTION|E/flutter|E flutter" ../emulator-out/logcat.txt; then
  exit 1
fi
