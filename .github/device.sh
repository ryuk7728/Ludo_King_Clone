set -euo pipefail
package=com.vinaykpro.ludoking
mkdir -p results
adb install -t app/build/outputs/apk/debug/app-debug.apk
adb install -t app/build/outputs/apk/androidTest/debug/app-debug-androidTest.apk
adb shell settings put secure immersive_mode_confirmations confirmed
adb shell settings put global policy_control immersive.preconfirms=*
adb logcat -c
adb shell setprop debug.hwui.renderer skiagl
adb shell cmd package compile -m speed -f "$package"
(sleep 13; adb exec-out screencap -p >results/match.png) &
timeout 55 adb shell am instrument -w -e class "$package.AndroidPortTest#trayEdgeRollsOnceOnlyForTheActivePlayer" "$package.test/androidx.test.runner.AndroidJUnitRunner" | tee results/device.txt || true
adb logcat -d -b crash > results/crash.txt
adb logcat -d -t 800 >results/logcat.txt
adb exec-out screencap -p >results/screen.png
grep 'OK (1 test)' results/device.txt
