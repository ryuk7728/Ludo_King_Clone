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
adb shell settings put global animator_duration_scale 1
timeout 420 adb shell am instrument -w -e class 'com.vinaykpro.ludoking.AndroidPortTest#crowdingAudit' "$package.test/androidx.test.runner.AndroidJUnitRunner" | tee results/test.txt || true
adb pull "/sdcard/Android/data/$package/files/." results/
adb logcat -d | grep DENSE_TAP > results/taps.txt || true
grep -E '^OK \(1 test\)' results/test.txt
