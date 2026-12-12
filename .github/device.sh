set -eu
package=com.vinaykpro.ludoking
mkdir -p results
adb install -t app/build/outputs/apk/debug/app-debug.apk
adb install -t app/build/outputs/apk/androidTest/debug/app-debug-androidTest.apk
failed=0
for case in screenReferences trayEdgeRollsOnceOnlyForTheActivePlayer; do
  adb logcat -c
  echo "$case"
  timeout 70s adb shell am instrument -w -e class "$package.AndroidPortTest#$case" "$package.test/androidx.test.runner.AndroidJUnitRunner" | tee results/"$case".txt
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
test "$(grep -l 'OK (1 test)' results/*.txt|wc -l)" -eq 2 && exit "$failed"
exit 1
