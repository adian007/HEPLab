// Cut logic and CSV accounting of the live Z analysis. The invariant mass is
// computed by Rust/WASM and checked by tools/verify_live_z.py, so it is stubbed here.
import assert from "node:assert/strict";
import {test} from "node:test";
import {analyze} from "../HEPLab.Web/wwwroot/js/z-analysis.mjs";
import {binsCsv} from "../HEPLab.Web/wwwroot/js/z-export.mjs";

const muon = (pt, charge, iso = 0.05, eta = 0) => [pt, eta, 0, 0.106, charge, iso];
const api = mass => ({
  memory: {buffer: new ArrayBuffer(80)},
  heplab_pair_mass_v1: () => mass,
  heplab_peak_bins_v1: () => 0,
  heplab_peak_v1: () => NaN,
});
const cuts = {pt: 20, iso: 0.15, opposite: true};

test("keeps the opposite-charge pair with the highest scalar pT", () => {
  const events = [[true, [muon(30, -1), muon(25, 1), muon(60, 1)]]];
  const result = analyze(events, api(91.2), cuts);
  assert.equal(result.selected, 1);
  assert.equal(result.candidates, 2);
  assert.deepEqual(result.records[0].pair.map(m => m.index), [0, 2]);
  assert.equal(result.histogram.counts[51], 1);
});

test("applies pT, eta, isolation and charge cuts", () => {
  const events = [
    [false, [muon(10, -1), muon(30, 1)]],
    [false, [muon(30, -1), muon(30, 1, 0.5)]],
    [false, [muon(30, -1, 0.05, 2.5), muon(30, 1)]],
    [false, [muon(30, 1), muon(30, 1)]],
  ];
  assert.equal(analyze(events, api(91), cuts).selected, 0);
  assert.equal(analyze(events, api(91), {...cuts, opposite: false}).selected, 1);
});

test("counts underflow and overflow and rejects invalid cuts", () => {
  const events = [[true, [muon(30, -1), muon(30, 1)]]];
  assert.equal(analyze(events, api(39.9), cuts).underflow, 1);
  assert.equal(analyze(events, api(140), cuts).overflow, 1);
  assert.equal(analyze(events, api(91), cuts).peak, null);
  for (const bad of [{pt: -1}, {iso: 3}, {opposite: "yes"}])
    assert.throws(() => analyze(events, api(91), {...cuts, ...bad}), RangeError);
});

test("CSV carries one row per bin plus the two flow rows", () => {
  const result = analyze([[true, [muon(30, -1), muon(30, 1)]]], api(91.5), cuts);
  const lines = binsCsv({schema: "s", config: {}, provenance: {}, result})
    .trimEnd().split("\r\n");
  assert.equal(lines.length, 2 + 102);
  assert.equal(lines.find(line => line.startsWith("51,")), "51,91,92,1,1,1,0,1");
});
