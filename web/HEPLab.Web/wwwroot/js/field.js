import { fieldEngine } from "./field-engine.mjs";

const el = id => document.getElementById(id);
const form = el("field-controls");
const error = el("field-error");
const file = el("field-file");
let run, result;

function render() {
  error.textContent = "";
  const pt = +el("pt").value, bz = +el("bz").value, path = +el("path").value;
  el("pt-value").value = pt + " GeV/c";
  el("bz-value").value = bz + " T";
  el("path-value").value = path + " m";
  result = run({pt_gev_c: pt, bz_t: bz, path_m: path, charge_e: +el("charge").value, intervals: 512});
  const points = result.points_m.map(([x, y]) => [240 + 208 * x / path, 240 - 208 * y / path]);
  el("orbit").setAttribute("points", points.join(" "));
  const [x, y] = points.at(-1);
  el("end").setAttribute("cx", x);
  el("end").setAttribute("cy", y);
  el("end").setAttribute("visibility", "visible");
  el("x-limit").textContent = "x  +" + path + " m";
  el("y-limit").textContent = "y  +" + path + " m";
  el("radius").textContent = result.radius_m === null ? "Straight" : result.radius_m.toPrecision(5) + " m";
  el("flight").textContent = result.flight_ns.toPrecision(5) + " ns";
  const [px, py] = result.points_m.at(-1);
  el("field-caption").textContent = "XY · Rust / WASM · End (" + px.toFixed(3) + ", " + py.toFixed(3) + ") m";
  el("orbit-title").textContent = "Muon from origin. " + el("field-caption").textContent;
}
form.addEventListener("input", event => { if (event.target !== file) render(); });
form.addEventListener("reset", () => queueMicrotask(render));
el("field-save").onclick = () => {
  const data = {version: 1, title: "Magnetic field laboratory", config: result.config, result};
  const link = document.createElement("a");
  link.href = URL.createObjectURL(new Blob([JSON.stringify(data)], {type:"application/json"}));
  link.download = "heplab-field-v1.json";
  link.click();
  setTimeout(() => URL.revokeObjectURL(link.href), 1000);
};
el("field-load").onclick = () => file.click();
file.onchange = async () => {
  const item = file.files[0];
  if (!item) return;
  try {
    if (item.size > 512000) throw new Error();
    const pkg = JSON.parse(await item.text());
    const c = pkg.config;
    if (pkg.version !== 1 || c.version !== 1 || c.model !== "uniform-muon-v1" || c.intervals !== 512 ||
        ![-1, 1].includes(c.charge_e)) throw new Error();
    const values = {pt: c.pt_gev_c, bz: c.bz_t, path: c.path_m};
    for (const [key, value] of Object.entries(values)) {
      const trial = el(key).cloneNode();
      trial.value = value;
      if (!Number.isFinite(value) || +trial.value !== value) throw new Error();
    }
    // Replay validated controls. Imported measurements never enter the plot.
    for (const [key, value] of Object.entries(values)) el(key).value = value;
    el("charge").value = c.charge_e;
    render();
  } catch { error.textContent = "Choose a compatible field laboratory v1 export with 512 intervals."; }
  finally { file.value = ""; }
};

try {
  const response = await fetch("/engine/field-v1.wasm");
  if (!response.ok) throw new Error();
  run = await fieldEngine(await response.arrayBuffer());
  render();
  form.querySelector("fieldset").disabled = false;
} catch {
  el("field-caption").textContent = "No calculation available";
  error.textContent = "The WebAssembly engine could not start. Reload the laboratory to retry.";
}
