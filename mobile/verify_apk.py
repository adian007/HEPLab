"""Verify that each Android ABI ships the matching Rust engine and Flutter runtime."""

import argparse
import struct
import subprocess
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZipFile

MACHINES = {"arm64-v8a": 183, "x86_64": 62}
EXPORTS = {
    "heplab_cascade_v1",
    "heplab_silicon_v2",
    "heplab_silicon_v1",
    "heplab_tracker_v1",
    "heplab_field_v1",
    "heplab_result_v1",
}


def verify(apk: Path, nm: Path) -> None:
    with ZipFile(apk) as archive, TemporaryDirectory() as tmp:
        for abi, machine in MACHINES.items():
            prefix = f"lib/{abi}/"
            archive.getinfo(prefix + "libflutter.so")
            data = archive.read(prefix + "libheplab_portable.so")
            if data[:6] != b"\x7fELF\x02\x01" or struct.unpack_from("<H", data, 18)[0] != machine:
                raise ValueError(f"Incorrect engine architecture for {abi}")
            library = Path(tmp) / "engine.so"
            library.write_bytes(data)
            symbols = subprocess.check_output([nm, "-D", "--defined-only", library], text=True)
            missing = EXPORTS - {line.split()[-1] for line in symbols.splitlines() if line.strip()}
            if missing:
                raise ValueError(f"{abi} missing exports {sorted(missing)}")
            print(f"{abi} verified Flutter runtime, Rust ELF header and all FFI exports")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk", type=Path)
    parser.add_argument("--nm", type=Path, required=True, help="NDK llvm-nm executable")
    args = parser.parse_args()
    verify(args.apk, args.nm)
