"""Capture each Highfits screen on an already connected Android emulator."""

import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import struct
import subprocess
import time
from urllib.error import URLError
from urllib.parse import urlencode
from urllib.request import ProxyHandler, build_opener

ROOT = Path(__file__).resolve().parent.parent
APP = "com.highfits.highfits_fitness"
WIDTH, HEIGHT, DENSITY = 750, 1624, 320
PNG_HEADER = b"\x89PNG\r\n\x1a\n"
METHOD = "ext.highfits.showScreen"


def find_adb():
    if command := shutil.which("adb"):
        return command
    candidates = [os.getenv("ANDROID_HOME"), os.getenv("ANDROID_SDK_ROOT")]
    if local := os.getenv("LOCALAPPDATA"):
        candidates.append(Path(local) / "Android" / "Sdk")
    for sdk in filter(None, candidates):
        path = Path(sdk) / "platform-tools" / ("adb.exe" if os.name == "nt" else "adb")
        if path.is_file():
            return str(path)
    raise SystemExit("Put adb on PATH or set ANDROID_HOME.")


def poll(task, seconds, description):
    until = time.monotonic() + seconds
    while time.monotonic() < until:
        if result := task():
            return result
        time.sleep(0.3)
    raise RuntimeError(description)


def main():
    catalog = json.loads((ROOT / "assets/design/screens.json").read_text(encoding="utf-8"))
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--device", required=True, help="ADB serial of an existing emulator")
    parser.add_argument("--apk", type=Path, default=ROOT / "build/app/outputs/flutter-apk/app-debug.apk")
    parser.add_argument("--output", type=Path, default=ROOT / "docs/screenshots")
    parser.add_argument("--screen", choices=list(catalog), nargs="+", default=list(catalog))
    args = parser.parse_args()
    executable = find_adb()

    def adb(*arguments, binary=False):
        options = {} if binary else {"encoding": "utf-8", "errors": "replace"}
        return subprocess.check_output(
            [executable, "-s", args.device, *arguments], timeout=90, **options
        )

    is_qemu = adb("shell", "getprop", "ro.kernel.qemu").strip() == "1"
    is_emulated = adb("shell", "getprop", "ro.hardware.egl").strip() == "emulation"
    if not (is_qemu or is_emulated):
        raise SystemExit("Choose an Android emulator for screenshot capture.")

    settings = {}
    for setting in ("size", "density"):
        result = adb("shell", "wm", setting)
        match = re.search(rf"Override {setting}: (\S+)", result)
        settings[setting] = match[1] if match else "reset"

    def service_address():
        pid = adb("shell", f"pidof {APP} || true").strip()
        if not pid:
            return None
        log = adb("logcat", "-d", "--pid", pid.split()[0], "-s", "flutter:I")
        match = re.search(r"service is listening on http://127\.0\.0\.1:(\d+)(/\S*)", log)
        return match.groups() if match else None

    def png():
        data = adb("exec-out", "screencap", "-p", binary=True)
        if len(data) >= 2048 and data.startswith(PNG_HEADER):
            if struct.unpack(">II", data[16:24]) == (WIDTH, HEIGHT):
                return data
        return None

    output = args.output
    opener = build_opener(ProxyHandler({}))
    forwarded = None
    fingerprints = {}
    try:
        print(adb("install", "-r", str(args.apk)).strip(), flush=True)
        adb("shell", "wm", "density", str(DENSITY))
        adb("shell", "wm", "size", f"{WIDTH}x{HEIGHT}")
        adb("shell", "am", "start", "-S", "-n", f"{APP}/.MainActivity")
        port, path = poll(service_address, 45, "The debug capture app did not expose a Dart VM service.")
        forwarded = adb("forward", "tcp:0", f"tcp:{port}").strip()

        def vm(method, **params):
            url = f"http://127.0.0.1:{forwarded}{path}{method}?{urlencode(params)}"
            with opener.open(url, timeout=15) as response:
                result = json.load(response)
            if "error" in result:
                raise RuntimeError(result["error"])
            return result["result"]

        def capture_isolate():
            try:
                for isolate in vm("getVM")["isolates"]:
                    info = vm("getIsolate", isolateId=isolate["id"])
                    if METHOD in info.get("extensionRPCs", []):
                        return isolate["id"]
            except (URLError, KeyError):
                pass
            return None

        isolate = poll(capture_isolate, 45, "The Highfits screenshot entry point did not start.")
        for theme in ("light", "dark"):
            directory = output / theme
            directory.mkdir(parents=True, exist_ok=True)
            for screen in args.screen:
                result = vm(METHOD, isolateId=isolate, screen=screen, theme=theme)
                if result.get("screen") != screen or result.get("theme") != theme:
                    raise RuntimeError(f"Could not display {theme}/{screen}")
                time.sleep(0.65)
                data = poll(png, 12, f"Could not capture {theme}/{screen} at {WIDTH}×{HEIGHT}.")
                digest = hashlib.sha256(data).hexdigest()
                if digest in fingerprints:
                    raise RuntimeError(f"{theme}/{screen} duplicates {fingerprints[digest]}")
                fingerprints[digest] = f"{theme}/{screen}"
                (directory / f"{screen}.png").write_bytes(data)
                print(f"{theme}/{screen}.png", flush=True)
    finally:
        if forwarded:
            adb("forward", "--remove", f"tcp:{forwarded}")
        for setting, original in settings.items():
            adb("shell", "wm", setting, original)


if __name__ == "__main__":
    main()
