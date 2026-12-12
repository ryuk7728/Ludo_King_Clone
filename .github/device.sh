set -euo pipefail
package=com.vinaykpro.ludoking
mkdir -p results
adb install -t app/build/outputs/apk/debug/app-debug.apk
adb install -t app/build/outputs/apk/androidTest/debug/app-debug-androidTest.apk
adb shell am start -W -n "$package/.HomeActivity"
sleep 6
adb shell uiautomator dump /sdcard/prompt.xml || true
if adb exec-out cat /sdcard/prompt.xml | grep -qi 'got it'; then
  adb shell input tap 944 607
fi
adb shell am force-stop "$package"
adb logcat -c
timeout 400 adb shell am instrument -w -e class "$package.AndroidPortTest" "$package.test/androidx.test.runner.AndroidJUnitRunner" | tee results/device.txt || true
adb logcat -d -b crash > results/crash.txt
adb logcat -d -t 800 >results/logcat.txt
adb exec-out screencap -p >results/screen.png
for frame in home select setup board six; do adb exec-out run-as "$package" cat files/"$frame".png >results/"$frame".png; done
grep 'OK (14 tests)' results/device.txt
