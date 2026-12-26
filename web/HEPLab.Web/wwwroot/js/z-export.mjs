import {analyze} from "./z-analysis.mjs";

export async function sha256(data) {
  const bytes = typeof data === "string" ? new TextEncoder().encode(data) : data;
  const hash = await crypto.subtle.digest("SHA-256", bytes);
  return Array.from(new Uint8Array(hash), b => b.toString(16).padStart(2, "0")).join("");
}

export async function runAnalysis(events, api, hashes, cuts) {
  const config = {
    pt: cuts.pt, iso: cuts.iso, opposite: cuts.opposite, abs_eta_lt: 2.4,
    pair_policy: "highest_scalar_pt_first_tie", model: "z-practice-v1",
    seed: 7, sample_sha256: hashes.sample, wasm_sha256: hashes.engine
  };
  const result = analyze(events, api, config);
  const provenance = {
    version: 1, model: config.model, backend: "JavaScript + Rust WebAssembly",
    config_sha256: await sha256(JSON.stringify(config)), validation: "tested", seed: 7,
    sources: ["heplab.labs.practice_events(4000, seed=7)", hashes.sample, hashes.engine],
    units: {mass: "GeV/c^2", pt: "GeV/c", phi: "rad", charge: "e", eta: "1", iso: "1"},
    numerical_settings: {precision: "f64", bins: 100, range: "[40,140)", fit_window: "[81,101)",
      fit: "Gaussian + flat, bin centers", width_gev: 2.5, scan_step_gev: 0.1,
      scan_range: "[86,96]", fraction_step: 0.02, minimum_entries: 100, minimum_log_gain: 10},
    limitations: ["Synthetic teaching sample. No experimental calibration.",
      "Selection can bias the peak. No fit uncertainty or significance claim.",
      "Independent unit-weight events. Statistical errors only."]
  };
  return {schema:"heplab-live-z-v1", config, provenance, result};
}

export function binsCsv(run) {
  const {config, provenance, result:r} = run;
  const lines = ["# " + JSON.stringify({schema:run.schema,config,provenance,
    selected:r.selected,candidates:r.candidates,truth_z:r.truth,accepted_z:r.accepted,
    peak_gev:r.peak,underflow:r.underflow,overflow:r.overflow}),
    "bin,low_gev,high_gev,count,raw_error,fraction,fraction_error,event_ids"];
  const total = r.selected - r.underflow - r.overflow;
  const ids = Array.from({length:102}, () => []);
  for (const row of r.records) ids[row.bin+1].push(row.event);
  for (let i=-1; i<=100; i++) {
    const events = ids[i+1], n = events.length;
    const p = total && i>=0 && i<100 ? n/total : null;
    lines.push([i,i<0 ? "" : i+40,i===100 ? "" : i+41,n,Math.sqrt(n),
      p,p===null ? "" : Math.sqrt(p*(1-p)/total),events.join(" ")].join(","));
  }
  return lines.join("\r\n")+"\r\n";
}

export async function replay(events, api, hashes, data) {
  if (data.schema !== "heplab-live-z-v1") throw new Error("Unknown JSON format.");
  const run = await runAnalysis(events,api,hashes,data.config);
  if (run.provenance.config_sha256 !== data.provenance?.config_sha256 ||
      Object.keys(data.config).length !== Object.keys(run.config).length ||
      Object.entries(run.config).some(([key,value]) => data.config[key] !== value))
    throw new Error("Configuration, sample or engine mismatch.");
  return run;
}
