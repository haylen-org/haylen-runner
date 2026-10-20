#!/usr/bin/env python3
"""Runs the UI tests of Haylen Runner with the probe app of `ui-tests/probe` on an Apple simulator, this Mac, an Android device or emulator, or this Windows machine.

It zips the probe with "haylen app zip" into a temporary folder, serves it with "haylen app serve", hands the tests its address, its folder and its zip, runs "haylen app test" with the target, the device and the options it does not know, and stops the server at the end. The Apple tests read them through the prefix "TEST_RUNNER_" of xcodebuild and the Windows tests from the environment, while the Android tests read a file that it pushes to the device with adb and removes afterwards. It uses the standard library of Python alone.
"""

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import threading
import time
from pathlib import Path


class RunnerUiTests:
    """The run of the UI tests of the runner with the probe that it serves."""

    ROOT = Path(__file__).resolve().parent.parent
    PROBE = ROOT / "ui-tests" / "probe"
    ADDRESS = re.compile(r"http://\S+/haylen/[0-9a-f]+/app\.zip")
    # How long the server may take to print its address, since it compiles the shaders of the probe and zips its package first.
    SERVE_SECONDS = 120
    # The file of the device that the Android tests read the probe from, in the folder that the shell of adb and the tests both reach.
    ANDROID_SETTINGS = "/data/local/tmp/haylen-runner-ui-tests.json"

    def __init__(self, options: argparse.Namespace, rest: list[str]) -> None:
        self.options = options
        self.rest = rest

    @staticmethod
    def relay(stream) -> None:
        for line in stream:
            print(line, end="", flush=True)

    @staticmethod
    def command(name: str, option: str) -> str:
        found = shutil.which(name)
        if found is None:
            raise SystemExit(f'The command "{name}" is not on the path. Put it on the path, or name it with "{option}".')
        return found

    def run(self) -> int:
        haylen = RunnerUiTests.command(self.options.haylen, "--haylen")
        android = self.options.target == "android"
        if android and not self.options.device:
            raise SystemExit('Name the running Android device or emulator by its serial with "--device", as "haylen devices" lists it.')

        with tempfile.TemporaryDirectory(prefix="runner-ui-tests-") as scratch:
            probe_zip = Path(scratch) / "probe.zip"
            zipped = subprocess.run([haylen, "app", "zip", str(RunnerUiTests.PROBE), "-o", str(probe_zip)], stdin=subprocess.DEVNULL)
            if zipped.returncode != 0:
                return zipped.returncode

            server = subprocess.Popen(
                [haylen, "app", "serve", str(RunnerUiTests.PROBE), "--port", self.options.port],
                stdin=subprocess.DEVNULL,
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                text=True,
                env={**os.environ, "NO_COLOR": "1"},
            )
            try:
                address = RunnerUiTests.wait_for_address(server)
                settings = {"RUNNER_ADDRESS": address, "RUNNER_PROBE": str(RunnerUiTests.PROBE), "RUNNER_PROBE_ZIP": str(probe_zip)}
                if android:
                    return self.run_on_android(haylen, settings, Path(scratch))
                return self.run_tests(haylen, settings)
            finally:
                server.terminate()
                server.wait(timeout=10)

    @staticmethod
    def wait_for_address(server: subprocess.Popen) -> str:
        """Prints the output of the server until it prints the address of the zip of the probe, and then relays the rest of its output, which tells what the probe did while the tests run."""
        deadline = time.monotonic() + RunnerUiTests.SERVE_SECONDS
        while time.monotonic() < deadline:
            line = server.stdout.readline()
            if not line:
                break
            print(line, end="", flush=True)
            found = RunnerUiTests.ADDRESS.search(line)
            if found:
                threading.Thread(target=RunnerUiTests.relay, args=(server.stdout,), daemon=True).start()
                return found[0]
        raise SystemExit(f"The probe was not served within {RunnerUiTests.SERVE_SECONDS} seconds.")

    def run_tests(self, haylen: str, settings: dict[str, str]) -> int:
        """Runs "haylen app test" with the settings in its environment, as they are for the Windows tests and with the prefix that xcodebuild hands the Apple tests."""
        environment = {**os.environ, **settings, **{f"TEST_RUNNER_{name}": value for name, value in settings.items()}}
        command = [haylen, "app", "test", str(RunnerUiTests.ROOT), "--target", self.options.target]
        if self.options.device:
            command += ["--device", self.options.device]
        return subprocess.run([*command, *self.rest], env=environment).returncode

    def run_on_android(self, haylen: str, settings: dict[str, str], scratch: Path) -> int:
        """Pushes the settings to the device, which the Android tests read, runs the tests and removes the file again."""
        adb = RunnerUiTests.command(self.options.adb, "--adb")
        device = ["-s", self.options.device]
        local = scratch / "settings.json"
        local.write_text(json.dumps({"address": settings["RUNNER_ADDRESS"]}), encoding="utf-8")
        subprocess.run([adb, *device, "push", str(local), RunnerUiTests.ANDROID_SETTINGS], check=True, stdin=subprocess.DEVNULL)
        try:
            return self.run_tests(haylen, settings)
        finally:
            subprocess.run([adb, *device, "shell", "rm", "-f", RunnerUiTests.ANDROID_SETTINGS], check=True, stdin=subprocess.DEVNULL)

    @staticmethod
    def main() -> int:
        parser = argparse.ArgumentParser(
            description='Run the UI tests of Haylen Runner with the probe app on an Apple simulator, this Mac, an Android device or emulator, or this Windows machine. Every other option goes to "haylen app test".'
        )
        parser.add_argument("--target", required=True, help='The target of the tests, such as "ios-simulator", "tvos-simulator", "macos", "android" or "windows".')
        parser.add_argument("--device", help='The device of the tests, as "haylen devices" lists it, which is the serial of a running device or emulator on Android.')
        parser.add_argument("--haylen", default="haylen", help='The command haylen of a checkout of Haylen, "haylen" on the path by default.')
        parser.add_argument("--adb", default="adb", help='The command adb of the Android SDK, "adb" on the path by default.')
        parser.add_argument("--port", default="8791", help="The port that serves the probe, 8791 by default.")
        options, rest = parser.parse_known_args(sys.argv[1:])
        return RunnerUiTests(options, rest).run()


if __name__ == "__main__":
    sys.exit(RunnerUiTests.main())
