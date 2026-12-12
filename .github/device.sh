set -eu
package=com.vinaykpro.ludoking
adb shell settings put secure immersive_mode_confirmations confirmed
adb shell settings put global policy_control immersive.preconfirms=*
adb shell settings put global window_animation_scale 0
adb shell settings put global transition_animation_scale 0
mkdir -p results
adb install -t app/build/outputs/apk/debug/app-debug.apk
adb install -t app/build/outputs/apk/androidTest/debug/app-debug-androidTest.apk
failed=0
for case in screenReferences trayEdgeRollsOnceOnlyForTheActivePlayer $(sed -n 's/.*public void \([a-zA-Z]*\)().*/\1/p' app/src/androidTest/java/*/*/*/AndroidPortTest.java | grep -Ev "useAQuietGuestProfile|trayEdgeRolls|screenReferences"); do
  adb logcat -c
  echo "$case"
  timeout 60s adb shell am instrument -w -e class "$package.AndroidPortTest#$case" "$package.test/androidx.test.runner.AndroidJUnitRunner" | tee results/"$case".txt
  if ! grep -q 'OK (1 test)' results/"$case".txt; then
    failed=1
    adb logcat -d -b crash | tee results/"$case"-crash.txt
    adb logcat -d -t 500 >results/"$case"-device.txt
    adb exec-out screencap -p >results/"$case"-screen.png
  fi
  if [ "$case" = screenReferences ]; then
    for frame in home select setup board six; do adb exec-out run-as "$package" cat files/"$frame".png >results/"$frame".png; done
  fi
done
test "$(grep -l 'OK (1 test)' results/*.txt|wc -l)" -eq 14 && exit "$failed"
exit 1
