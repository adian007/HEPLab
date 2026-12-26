"""Verify browser selection, flow, truth and fitted peak with a real wasm module."""

import csv
import hashlib
import json
import math
import subprocess
import sys
from itertools import combinations
from pathlib import Path

from heplab.physics.reference import FourVector
from heplab.schema.scientific import RunProvenance

ROOT = Path(__file__).resolve().parents[1]
NODE = """
import {readFileSync} from 'node:fs';
import assert from 'node:assert/strict';
import {binsCsv, replay, runAnalysis, sha256} from './web/HEPLab.Web/wwwroot/js/z-export.mjs';
const engine = readFileSync(process.argv[1]);
const sample = readFileSync('./web/HEPLab.Web/wwwroot/assets/z-events-v1.json');
const api = (await WebAssembly.instantiate(engine)).instance.exports;
const hashes = {sample:await sha256(sample),engine:await sha256(engine)};
const cuts = JSON.parse(readFileSync(0,'utf8'));
const events = JSON.parse(sample);
const results = [];
for (const [pt,iso,opposite] of cuts) {
  const run = await runAnalysis(events,api,hashes,{pt,iso,opposite});
  const saved = structuredClone(run);
  saved.config = Object.fromEntries(Object.entries(saved.config).reverse());
  saved.result.masses = [9999];
  assert.deepEqual(await replay(events,api,hashes,saved),run);
  await assert.rejects(replay(events,api,{...hashes,sample:"altered"},run));
  await assert.rejects(replay(events,api,hashes,{...run,config:{...run.config,extra:true}}));
  saved.config.pt++;
  await assert.rejects(replay(events,api,hashes,saved));
  await assert.rejects(replay(events,api,{...hashes,engine:"altered"},run));
  results.push([run,binsCsv(run)]);
}
console.log(JSON.stringify(results));
"""


def reference_peak(bins):
    """Independent multinomial grid search in log-probability space."""
    n = sum(bins)
    if n < 100:
        return None
    best = (-math.inf, None)
    for i in range(101):
        mean = (860 + i) / 10
        weights = [math.exp(-((81.5 + j - mean) ** 2) / 12.5) for j in range(20)]
        for k in range(1, 51):
            scale = k / (50 * sum(weights))
            base = (50 - k) / 1000
            score = sum(c * math.log(base + scale * w) for c, w in zip(bins, weights, strict=True))
            if score > best[0]:
                best = (score, mean)
    if best[0] + n * math.log(20) < 10 or best[1] in (86.0, 96.0):
        return None
    return best[1]


def verify(wasm):
    events = json.loads((ROOT / "web/HEPLab.Web/wwwroot/assets/z-events-v1.json").read_bytes())
    cuts = [(20, 0.15, True), (0, 2, False), (35, 0.05, True), (200, 0, True)]
    results = json.loads(
        subprocess.check_output(
            ["node", "--input-type=module", "-e", NODE, str(wasm.resolve())],
            cwd=ROOT,
            input=json.dumps(cuts).encode(),
        )
    )
    for (pt, iso, opposite), (run, exported) in zip(cuts, results, strict=True):
        provenance = RunProvenance.model_validate(run["provenance"])
        assert provenance.seed == 7
        assert run["config"]["wasm_sha256"] == hashlib.sha256(wasm.read_bytes()).hexdigest()
        assert (
            run["config"]["sample_sha256"]
            == hashlib.sha256(
                (ROOT / "web/HEPLab.Web/wwwroot/assets/z-events-v1.json").read_bytes()
            ).hexdigest()
        )
        result = run["result"]
        header, *lines = exported.splitlines()
        assert json.loads(header[2:])["provenance"] == run["provenance"]
        rows = list(csv.DictReader(lines))
        assert len(rows) == 102
        in_range = sum(result["histogram"]["counts"])
        for i, row in enumerate(rows, -1):
            ids = [r["event"] for r in result["records"] if r["bin"] == i]
            assert list(map(int, row["event_ids"].split())) == ids
            assert int(row["count"]) == len(ids)
            if 0 <= i < 100 and in_range:
                p = len(ids) / in_range
                assert float(row["fraction"]) == p
                assert math.isclose(float(row["fraction_error"]), math.sqrt(p * (1 - p) / in_range))
            else:
                assert row["fraction_error"] == row["fraction"] == ""
        counts = [0] * 100
        pairs = selected = accepted = low = high = 0
        for number, (signal, muons) in enumerate(events, 1):
            good = [m for m in muons if m[0] >= pt and abs(m[1]) < 2.4 and m[5] <= iso]
            candidates = [
                (a, b) for a, b in combinations(good, 2) if not opposite or a[4] * b[4] < 0
            ]
            pairs += len(candidates)
            if not candidates:
                continue
            a, b = max(candidates, key=lambda pair: pair[0][0] + pair[1][0])
            mass = (
                FourVector.from_pt_eta_phi_mass(*a[:4]) + FourVector.from_pt_eta_phi_mass(*b[:4])
            ).physical_mass
            assert math.isclose(mass, result["masses"][selected], rel_tol=2e-11, abs_tol=2e-10)
            record = result["records"][selected]
            assert record["event"] == number and record["truth_z"] == signal
            assert record["candidates"] == len(candidates)
            assert record["mass_gev"] == result["masses"][selected]
            assert record["bin"] == max(-1, min(100, int(mass) - 40))
            for obj, source in zip(record["pair"], (a, b), strict=True):
                assert obj["index"] == muons.index(source)
                assert [obj[k] for k in ("pt", "eta", "phi", "mass", "charge", "iso")] == source
            selected += 1
            accepted += signal
            if mass < 40:
                low += 1
            elif mass >= 140:
                high += 1
            else:
                counts[int(mass) - 40] += 1
        assert (pairs, selected, accepted, low, high) == tuple(
            result[k] for k in ("candidates", "selected", "accepted", "underflow", "overflow")
        )
        assert result["truth"] == sum(row[0] for row in events)
        assert counts == result["histogram"]["counts"]
        peak = reference_peak(counts[41:61])
        assert result["peak"] is None if peak is None else math.isclose(result["peak"], peak)
        print(pt, iso, opposite, selected, pairs, result["peak"])
    results = [r["result"] for r, _ in results]
    assert 89 < results[0]["peak"] < 93
    assert results[-1]["peak"] is None and results[-1]["selected"] == 0


if __name__ == "__main__":
    verify(Path(sys.argv[1]))
