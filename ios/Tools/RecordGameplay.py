"""Run the demo on the selected simulator and close the video before exporting it."""

import os
from pathlib import Path
import shutil
import signal
import subprocess
import sys
from threading import Event, Thread
import time


def record_gameplay(device: str, directory: Path) -> None:
    simctl = subprocess.check_output(["xcrun", "--find", "simctl"], text=True).strip()
    project_options = [
        "-project", "ios/LudoApp.xcodeproj", "-scheme", "LudoApp",
        "-destination", f"platform=iOS Simulator,id={device}",
        "-derivedDataPath", str(directory / "ludo-demo-build"),
        f"ARCHS={os.uname().machine}", "ONLY_ACTIVE_ARCH=YES", "CODE_SIGNING_ALLOWED=NO",
    ]
    boot = subprocess.Popen([simctl, "bootstatus", device, "-b"])
    try:
        subprocess.run(["xcodebuild", "build-for-testing", *project_options], check=True)
        if boot.wait(timeout=480):
            raise RuntimeError("The iPhone 17 simulator did not finish starting.")
    finally:
        if boot.poll() is None:
            boot.terminate()
            boot.wait(timeout=15)
    movie = directory / "raw-gameplay.mov"
    recording = subprocess.Popen(
        [simctl, "io", device, "recordVideo", "--codec=h264", str(movie)],
        stdin=subprocess.DEVNULL, start_new_session=True,
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, encoding="utf-8",
    )
    recording_ready = Event()

    def watch_recorder() -> None:
        assert recording.stdout is not None
        for line in recording.stdout:
            if "Recording started" in line and not recording_ready.is_set():
                (directory / "gameplay-start.txt").write_text(str(time.time()), encoding="utf-8")
                recording_ready.set()
            print(line, end="", flush=True)

    Thread(target=watch_recorder, daemon=True).start()
    try:
        if not recording_ready.wait(timeout=90):
            raise RuntimeError("The simulator did not confirm that recording started.")
        command = [
            "xcodebuild", "test-without-building", *project_options,
            "-parallel-testing-enabled", "NO",
            "-only-testing:LudoAppUITests/LudoAppUITests/testGameplayVideo",
            "-resultBundlePath", str(directory / "iPhone17.xcresult"),
        ]
        with (directory / "ludo-ui-tests.log").open("w", encoding="utf-8") as log:
            with subprocess.Popen(
                command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
                encoding="utf-8", errors="replace",
            ) as tests:
                assert tests.stdout is not None
                for line in tests.stdout:
                    log.write(line)
                    print(line, end="", flush=True)
                result = tests.wait()
    finally:
        if recording.poll() is None:
            recording.send_signal(signal.SIGINT)
        try:
            recording.wait(timeout=30)
        except subprocess.TimeoutExpired:
            recording.kill()
            recording.wait()
            raise RuntimeError("The simulator recorder did not finalize the movie.")
    container = subprocess.check_output(
        [simctl, "get_app_container", device, "com.ryuk7728.tableludo", "data"], text=True
    ).strip()
    shutil.copyfile(Path(container) / "tmp/gameplay-cues.txt", directory / "gameplay-cues.txt")
    if result:
        raise subprocess.CalledProcessError(result, command)
    if not movie.is_file() or movie.stat().st_size == 0:
        raise RuntimeError("The simulator did not produce a movie.")


if __name__ == "__main__":
    record_gameplay(sys.argv[1], Path(sys.argv[2]))
