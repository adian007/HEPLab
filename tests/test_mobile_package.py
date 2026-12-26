"""Exercise APK verification without requiring an Android installation."""

from unittest.mock import patch
from zipfile import ZipFile

import pytest
from mobile.verify_apk import EXPORTS, MACHINES, verify


@pytest.mark.parametrize("fault", ["none", "architecture", "symbol", "missing"])
def test_apk_contract(tmp_path, fault):
    apk = tmp_path / "test.apk"
    with ZipFile(apk, "w") as archive:
        for abi, machine in MACHINES.items():
            prefix = f"lib/{abi}/"
            archive.writestr(prefix + "libflutter.so", b"runtime")
            if abi == "x86_64" and fault == "missing":
                continue
            tag = 0 if fault == "architecture" else machine
            header = b"\x7fELF\x02\x01" + bytes(12) + tag.to_bytes(2, "little")
            archive.writestr(prefix + "libheplab_portable.so", header)
    symbols = sorted(EXPORTS)
    if fault == "symbol":
        symbols.remove("heplab_result_v1")
    exports = "".join(f"001 T {symbol}\n" for symbol in symbols)
    with patch("mobile.verify_apk.subprocess.check_output", return_value=exports):
        if fault == "none":
            verify(apk, tmp_path / "llvm-nm")
        else:
            with pytest.raises(KeyError if fault == "missing" else ValueError):
                verify(apk, tmp_path / "llvm-nm")
