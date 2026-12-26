"""Measure cold process activity launches on a dedicated offline emulator."""

import argparse
import json
import re
import statistics
import subprocess
import time

PACKAGE = "org.heplab.heplab_mobile"


def measure(adb, serial, count):
    if not re.fullmatch(r"emulator-\d+", serial) or not 1 <= count <= 10:
        raise ValueError("expected an emulator serial and 1 to 10 samples")

    def shell(*args):
        return subprocess.check_output(
            [adb, "-s", serial, "shell", *args], text=True, timeout=60
        ).strip()

    if shell("cmd", "connectivity", "airplane-mode") != "enabled":
        raise RuntimeError("use a dedicated emulator in airplane mode")
    samples = []
    failures = []
    for _ in range(count):
        shell("am", "force-stop", PACKAGE)
        time.sleep(1)
        report = shell("am", "start", "-W", "-n", PACKAGE + "/.MainActivity")
        fields = dict(re.findall(r"^(\w+): (.+)$", report, re.MULTILINE))
        if fields.get("Status") != "ok" or fields.get("LaunchState") != "COLD":
            failures.append(report)
        else:
            samples.append(int(fields["TotalTime"]))
        time.sleep(4)
    return {
        "android_api": shell("getprop", "ro.build.version.sdk"),
        "abi": shell("getprop", "ro.product.cpu.abi"),
        "serial": serial,
        "activity_total_ms": samples,
        "failures": failures,
        "median_ms": statistics.median(samples) if samples else None,
        "scope": "Cold process, warm OS caches. First activity display only.",
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--adb", default="adb")
    parser.add_argument("--serial", required=True)
    parser.add_argument("--count", type=int, default=3)
    args = parser.parse_args()
    data = measure(args.adb, args.serial, args.count)
    print(json.dumps(data, indent=2))
    if data["failures"]:
        raise SystemExit(1)
