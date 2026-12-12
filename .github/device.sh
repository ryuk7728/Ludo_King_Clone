set -euo pipefail
package=com.vinaykpro.ludoking
mkdir -p results
adb install -t app/build/outputs/apk/debug/app-debug.apk
adb install -t app/build/outputs/apk/androidTest/debug/app-debug-androidTest.apk
adb shell settings put secure immersive_mode_confirmations confirmed
adb shell settings put global policy_control immersive.preconfirms=*
for setting in animator_duration_scale transition_animation_scale window_animation_scale; do adb shell settings put global "$setting" 0; done
adb logcat -c
adb shell setprop debug.hwui.renderer skiagl
adb shell cmd package compile -m speed -f "$package"
(sleep 42; adb exec-out screencap -p > results/during.png; adb logcat -d -s LudoStack TestRunner ActivityScenario >results/during.txt; tail -80 results/during.txt) &
timeout 230 adb shell am instrument -w -e class "$package.AndroidPortTest" "$package.test/androidx.test.runner.AndroidJUnitRunner" | tee results/device.txt || true
adb logcat -d -b crash > results/crash.txt
adb logcat -d -t 800 >results/logcat.txt
adb exec-out screencap -p >results/screen.png
for frame in home select setup board six; do adb exec-out run-as "$package" cat files/"$frame".png >results/"$frame".png; done
grep 'OK (14 tests)' results/device.txt
