set -euo pipefail
package=com.vinaykpro.ludoking
mkdir -p results
adb install -t app/build/outputs/apk/debug/app-debug.apk
adb install -t app/build/outputs/apk/androidTest/debug/app-debug-androidTest.apk
adb shell settings put secure immersive_mode_confirmations confirmed
adb shell settings put global policy_control immersive.preconfirms=*
adb shell settings put global animator_duration_scale 0
timeout 360 adb shell am instrument -w -e class 'com.vinaykpro.ludoking.AndroidPortTest#exportMenuScreensForComparison,com.vinaykpro.ludoking.AndroidPortTest#completeQuickMatchShowsWinnerAndRestoresResults' "$package.test/androidx.test.runner.AndroidJUnitRunner" | tee results/device.txt
adb pull "/sdcard/Android/data/$package/files/." results/
grep -E '^OK \(2 tests\)' results/device.txt
