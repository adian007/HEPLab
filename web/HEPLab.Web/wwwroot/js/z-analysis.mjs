// Inputs are synthetic truth labels and reconstructed [pt, eta, phi, mass, charge, iso].
export function analyze(events, api, {pt, iso, opposite}) {
  if (!Number.isFinite(pt) || pt < 0 || pt > 200 || !Number.isFinite(iso) ||
      iso < 0 || iso > 2 || typeof opposite !== "boolean") throw new RangeError("Invalid cuts");
  const counts = Array(100).fill(0), masses = [], records = [];
  let candidates = 0, truth = 0, accepted = 0, underflow = 0, overflow = 0;
  for (const [index, [signal, muons]] of events.entries()) {
    const before = candidates;
    if (signal) truth++;
    const good = muons.filter(m => m[0] >= pt && Math.abs(m[1]) < 2.4 && m[5] <= iso);
    let best = -1, pair;
    for (let i = 0; i < good.length; i++) {
      for (let j = i+1; j < good.length; j++) {
        const a = good[i], b = good[j];
        if (opposite && a[4] !== -b[4]) continue;
        candidates++;
        if (a[0]+b[0] > best) {
          best = a[0]+b[0];
          pair = [a,b];
        }
      }
    }
    if (!pair) continue;
    const [a,b] = pair;
    const mass = api.heplab_pair_mass_v1(a[0],a[1],a[2],a[3],b[0],b[1],b[2],b[3]);
    if (!Number.isFinite(mass)) throw new Error("Invalid pair");
    records.push({
      event: index + 1, truth_z: signal, candidates: candidates - before,
      bin: mass < 40 ? -1 : mass >= 140 ? 100 : Math.floor(mass) - 40,
      mass_gev: mass,
      pair: pair.map(m => ({
        index: muons.indexOf(m), pt: m[0], eta: m[1], phi: m[2],
        mass: m[3], charge: m[4], iso: m[5]
      }))
    });
    masses.push(mass);
    if (signal) accepted++;
    if (mass < 40) underflow++;
    else if (mass >= 140) overflow++;
    else counts[Math.floor(mass)-40]++;
  }
  const ptr = api.heplab_peak_bins_v1();
  new Uint32Array(api.memory.buffer, ptr, 20).set(counts.slice(41,61));
  const peak = api.heplab_peak_v1();
  return {records, selected:masses.length, candidates, masses, truth, accepted, underflow, overflow,
    peak:Number.isFinite(peak) ? peak : null,
    histogram:{counts, edges:Array.from({length:101}, (_,i)=>40+i)}};
}
