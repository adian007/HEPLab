"""Stage Rust libraries for Flutter. Run from the checkout before building."""

import argparse
import os
import platform
import shutil
import subprocess
from pathlib import Path

MOBILE = Path(__file__).resolve().parent
PORTABLE = MOBILE.parent / "kernels/portable"


def build(target, env):
    subprocess.run(
        ["cargo", "build", "--release", "--locked", "--target", target, "--target-dir", "target"],
        cwd=PORTABLE,
        env=env,
        check=True,
    )
    return PORTABLE / "target" / target / "release"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("platform", choices=["android", "ios"])
    args = parser.parse_args()
    if args.platform == "ios":
        lib = build("aarch64-apple-ios", os.environ)
        shutil.copy2(lib / "libheplab_portable.a", MOBILE / "ios/Flutter")
        return
    ndk = Path(os.environ["ANDROID_NDK_HOME"])
    host = {"Darwin": "darwin", "Windows": "windows", "Linux": "linux"}[platform.system()]
    tools = ndk / "toolchains/llvm/prebuilt" / f"{host}-x86_64/bin"
    suffix = ".cmd" if host == "windows" else ""
    for target, abi in [("aarch64-linux-android", "arm64-v8a"), ("x86_64-linux-android", "x86_64")]:
        linker = tools / f"{target}24-clang{suffix}"
        env = {
            **os.environ,
            "CARGO_TARGET_" + target.upper().replace("-", "_") + "_LINKER": str(linker),
        }
        lib = build(target, env)
        output = MOBILE / "android/app/src/main/jniLibs" / abi
        output.mkdir(parents=True, exist_ok=True)
        shutil.copy2(lib / "libheplab_portable.so", output)


if __name__ == "__main__":
    main()
