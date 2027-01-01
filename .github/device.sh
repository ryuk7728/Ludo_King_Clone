set -euo pipefail
package=com.vinaykpro.ludoking.table285
mkdir -p results
adb install -t app/build/outputs/apk/debug/app-debug.apk
adb install -t app/build/outputs/apk/androidTest/debug/app-debug-androidTest.apk
adb shell settings put secure immersive_mode_confirmations confirmed
adb shell settings put global policy_control immersive.preconfirms=*
adb logcat -c
adb shell setprop debug.hwui.renderer skiagl
adb shell cmd package compile -m speed -f "$package"
timeout 480 adb shell am instrument -w "$package.test/androidx.test.runner.AndroidJUnitRunner" | tee results/device.txt || true
adb logcat -d -b crash > results/crash.txt
adb logcat -d -t 800 >results/logcat.txt
adb exec-out screencap -p >results/screen.png
adb pull "/sdcard/Android/data/$package/files/four.png" results/four.png || true
grep -E '^OK \([1-9][0-9]* tests?\)' results/device.txt
