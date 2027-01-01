set -euo pipefail
package=com.vinaykpro.ludoking.table287
mkdir -p results
adb install -t app/build/outputs/apk/debug/app-debug.apk
adb install -t app/build/outputs/apk/androidTest/debug/app-debug-androidTest.apk
adb shell settings put secure immersive_mode_confirmations confirmed
adb shell settings put global policy_control immersive.preconfirms=*
adb logcat -c
adb shell setprop debug.hwui.renderer skiagl
adb shell cmd package compile -m speed -f "$package"
# Exercise real animations and retain per-frame measurements even when screenrecord
# is unavailable on an emulator image.
# Match the encoder resolution for the live pass to avoid scaling every rendered frame.
adb shell wm size 720x1600
adb shell wm density 267
adb shell settings put global animator_duration_scale 1
adb shell settings get global animator_duration_scale > results/animator.txt
adb shell screenrecord --size 720x1600 --bit-rate 5000000 --time-limit 75 /sdcard/motion.mp4 >results/recorder.txt 2>&1 &
recorder=$!
timeout 150 adb shell am instrument -w -e motion true \
  -e class 'com.vinaykpro.ludoking.AndroidPortTest#liveReturnsAndStacks' \
  "$package.test/androidx.test.runner.AndroidJUnitRunner" | tee results/motion.txt || true
adb shell pkill -INT screenrecord || true
wait "$recorder" || true
adb pull /sdcard/motion.mp4 results/motion.mp4 || true
for file in motion.csv stacks.png selected.png landed.png; do
  adb pull "/sdcard/Android/data/$package/files/$file" "results/$file" || true
done
# Restore the original 1080p regression profile after the dedicated animation pass.
adb shell wm size 1080x2400
adb shell wm density 400
adb shell settings put global animator_duration_scale 0
timeout 480 adb shell am instrument -w "$package.test/androidx.test.runner.AndroidJUnitRunner" | tee results/device.txt || true
adb logcat -d -b crash > results/crash.txt
adb logcat -d -t 800 >results/logcat.txt
adb exec-out screencap -p >results/screen.png
for file in four.png neighbors.png pair.png pairSelected.png; do
  adb pull "/sdcard/Android/data/$package/files/$file" "results/$file"
done
grep -E '^OK \([1-9][0-9]* tests?\)' results/device.txt
grep -E '^OK \(1 test\)' results/motion.txt
test -s results/motion.csv
