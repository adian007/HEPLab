"""Compare the compiled web and native ABI to independent Python vacuum motion."""

import argparse
import ctypes
import json
import math
import subprocess
from pathlib import Path

from heplab.physics.constants import MUON_MASS_GEV
from heplab.physics.reference import FourVector, TrackState, propagate_uniform_bz
from heplab.schema.scientific import TrajectoryResult

ROOT = Path(__file__).resolve().parents[1]
NODE = """
import {readFileSync} from 'node:fs';
import {fieldEngine} from './web/HEPLab.Web/wwwroot/js/field-engine.mjs';
const run = await fieldEngine(readFileSync(process.argv[1]));
console.log(JSON.stringify(JSON.parse(readFileSync(0, 'utf8')).map(run)));
"""


def native_results(path, configs):
    lib = ctypes.CDLL(str(path.resolve()))
    run = lib.heplab_field_v1
    run.argtypes = [
        ctypes.c_double,
        ctypes.c_double,
        ctypes.c_int32,
        ctypes.c_double,
        ctypes.c_uint32,
    ]
    run.restype = ctypes.c_uint32
    data = lib.heplab_result_v1
    data.restype = ctypes.c_void_p
    for c in configs:
        size = run(c["pt_gev_c"], c["bz_t"], c["charge_e"], c["path_m"], c["intervals"])
        yield json.loads(ctypes.string_at(data(), size))


def verify(config, raw, backend):
    result = TrajectoryResult.model_validate_json(json.dumps(raw))
    assert result.provenance.backend == backend
    assert result.config.model_dump(exclude={"version", "model"}) == config
    pt = config["pt_gev_c"]
    state = TrackState(
        (0.0, 0.0, 0.0), FourVector(math.hypot(pt, MUON_MASS_GEV), pt, 0.0, 0.0), config["charge_e"]
    )
    for i, point in enumerate(result.points_m):
        end = propagate_uniform_bz(
            state, config["path_m"] * i / config["intervals"], config["bz_t"]
        )
        for a, b in zip(point, end.position, strict=True):
            assert math.isclose(a, b, rel_tol=2e-11, abs_tol=2e-10), (config, i, a, b)
    assert math.isclose(end.time_ns, result.flight_ns, rel_tol=2e-11, abs_tol=2e-10)
    assert result.max_momentum_drift_gev_c < 2e-10


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--native", required=True, type=Path)
    parser.add_argument("--wasm", required=True, type=Path)
    parser.add_argument("--android-results", type=Path, help="JSON lines from android_probe.c")
    args = parser.parse_args()
    configs = [
        dict(pt_gev_c=p, bz_t=b, charge_e=q, path_m=4.0, intervals=128)
        for p in (0.1, 1.0, 100.0)
        for b in (-3.8, 0.0, 1e-9, 2.0)
        for q in (-1, 1)
    ]
    if args.android_results:
        lines = args.android_results.read_bytes().splitlines()
        for config, line in zip(configs, lines, strict=True):
            verify(config, json.loads(line), "rust-native")
        print(f"{len(lines)} Android native cases passed")
    web = json.loads(
        subprocess.check_output(
            ["node", "--input-type=module", "-e", NODE, str(args.wasm.resolve())],
            input=json.dumps(configs).encode(),
            cwd=ROOT,
        )
    )
    for c, native, wasm in zip(configs, native_results(args.native, configs), web, strict=True):
        verify(c, native, "rust-native")
        verify(c, wasm, "rust-wasm")
    print(f"{len(configs)} cases each for native and WebAssembly, 129 samples per case")


if __name__ == "__main__":
    main()
