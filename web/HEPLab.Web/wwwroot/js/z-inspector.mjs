import {binsCsv, replay, runAnalysis, sha256} from "./z-export.mjs";

async function load(url) {
  const response = await fetch(url);
  if (!response.ok) throw new Error("Missing laboratory asset");
  return response.arrayBuffer();
}

function download(content, name, type) {
  const a = document.createElement("a");
  a.href = URL.createObjectURL(new Blob([content], {type}));
  a.download = name;
  a.click();
  setTimeout(() => URL.revokeObjectURL(a.href), 5000);
}

export async function mount(root, draw) {
  const [sample, engine] = await Promise.all([load("/assets/z-events-v1.json"),load("/engine/field-v1.wasm")]);
  const events = JSON.parse(new TextDecoder().decode(sample));
  const api = (await WebAssembly.instantiate(engine)).instance.exports;
  const hashes = {sample:await sha256(sample),engine:await sha256(engine)};
  const get = id => root.querySelector("#"+id);
  const pt = get("live-pt"), iso = get("live-iso"), os = get("live-os");
  const chart = get("live-spectrum"), summary = get("live-summary"), status = get("z-status");
  const bin = get("z-bin"), event = get("z-event"), table = get("z-pair");
  let run, rows = [], generation = 0;

  function redraw() {
    if (run && root.open) draw(chart, run.result, Number(bin.value));
  }

  function inspect() {
    const row = rows[event.selectedIndex];
    get("z-prev").disabled = !row || event.selectedIndex === 0;
    get("z-next").disabled = !row || event.selectedIndex === rows.length-1;
    table.hidden = !row;
    const body = table.tBodies[0];
    body.replaceChildren();
    get("z-record").textContent = row
      ? "Event " + row.event + " · " + row.mass_gev.toFixed(4) + " GeV/c² · " +
        row.candidates + " candidate pair(s) · " + (row.truth_z ? "Truth Z" : "Continuum")
      : "No events in this interval.";
    if (!row) return;
    for (const m of row.pair) {
      const tr = body.insertRow();
      for (const value of [m.index,m.charge,...[m.pt,m.eta,m.phi,m.iso].map(v=>v.toFixed(4))])
        tr.insertCell().textContent = value;
    }
  }

  function selectBin() {
    rows = run.result.records.filter(r => r.bin === Number(bin.value));
    event.replaceChildren(...rows.map(r => new Option("#"+r.event+" · "+r.mass_gev.toFixed(3),r.event)));
    event.disabled = !rows.length;
    inspect();
    redraw();
  }

  function display(next) {
    run = next;
    const r = run.result;
    summary.textContent = r.selected+" events · "+r.candidates+" pairs · Z efficiency "+
      (100*r.accepted/r.truth).toFixed(1)+"% · "+(r.underflow+r.overflow)+" outside 40–140 GeV";
    get("live-fit").textContent = r.peak===null ? "Insufficient support for an interior peak." :
      "Fitted peak "+r.peak.toFixed(1)+" GeV/c² · 0.1 GeV scan spacing";
    const counts = r.histogram.counts;
    bin.replaceChildren(...[r.underflow,...counts,r.overflow].map((n,k) =>
      new Option((k===0 ? "< 40" : k===101 ? "≥ 140" : "["+(39+k)+", "+(40+k)+")")+" · "+n,k-1)));
    bin.value = String(counts.indexOf(Math.max(...counts)));
    chart.hidden = get("z-inspector").hidden = false;
    get("z-json").disabled = get("z-csv").disabled = false;
    selectBin();
  }

  async function update(file) {
    const ticket = ++generation;
    run = null;
    chart.hidden = get("z-inspector").hidden = true;
    get("z-json").disabled = get("z-csv").disabled = true;
    get("live-fit").textContent = status.textContent = "";
    summary.textContent = "Recomputing…";
    try {
      let next;
      if (file) {
        if (file.size > 5000000) throw new Error("File too large.");
        next = await replay(events,api,hashes,JSON.parse(await file.text()));
      } else {
        if (!pt.validity.valid || !iso.validity.valid) throw new Error("Invalid cuts");
        next = await runAnalysis(events,api,hashes,{pt:pt.valueAsNumber,iso:iso.valueAsNumber,opposite:os.checked});
      }
      if (ticket !== generation) return;
      if (file) {
        pt.value = next.config.pt;
        iso.value = next.config.iso;
        os.checked = next.config.opposite;
        status.textContent = "Recomputed from verified inputs. Saved measurements ignored.";
      }
      display(next);
    } catch {
      if (ticket !== generation) return;
      summary.textContent = file ? "Cannot replay. Check file format, configuration and engine version." :
        "Enter pT from 0 to 200 and isolation from 0 to 2.";
    }
  }

  chart.onclick = e => {
    const x = e.clientX-chart.getBoundingClientRect().left-35;
    const width = chart.clientWidth-43;
    if (!run || x<0 || x>=width) return;
    bin.value = String(Math.floor(100*x/width));
    selectBin();
  };
  bin.onchange = selectBin;
  event.onchange = inspect;
  get("z-prev").onclick = () => { event.selectedIndex--; inspect(); };
  get("z-next").onclick = () => { event.selectedIndex++; inspect(); };
  get("z-json").onclick = () => download(JSON.stringify(run),"heplab-z-v1.json","application/json");
  get("z-csv").onclick = () => download(binsCsv(run),"heplab-z-v1.csv","text/csv");
  get("z-replay").disabled = false;
  get("z-replay").onclick = () => get("z-file").click();
  get("z-file").onchange = e => {
    const file = e.target.files[0];
    e.target.value = "";
    if (file) update(file);
  };
  const controls = root.querySelector("fieldset");
  controls.disabled = false;
  controls.oninput = () => update();
  window.addEventListener("resize",redraw);
  document.addEventListener("heplab:theme",redraw);
  root.addEventListener("toggle",redraw);
  await update();
}
