"""Render the paper's simulated dimuon from the checked-in DELPHES fixture."""

from __future__ import annotations

import math
from pathlib import Path

import matplotlib.pyplot as plt
from matplotlib.patches import Circle

from heplab.physics import invariant_mass
from heplab.physics.detector import geometry, trajectory
from heplab.physics.reference import FourVector, TrackState
from heplab.readers.delphes import read_events

ROOT = Path(__file__).resolve().parents[1]
ENTRY = 4


def main() -> None:
    fixture = ROOT / "tests/golden/delphes_sample.root"
    event = next(read_events(fixture, entry_start=ENTRY, entry_stop=ENTRY + 1))
    muons = event["Muon"]
    if len(muons) != 2 or muons[0]["charge"] * muons[1]["charge"] != -1:
        raise ValueError("paper event requires exactly one opposite-charge pair")
    mass = invariant_mass(*muons)
    background = "#0d182a"
    labels = "#dae6f7"
    grid = "#354965"
    fig, (xy, rz) = plt.subplots(1, 2, figsize=(10, 4.5), layout="constrained")
    fig.patch.set_facecolor(background)
    for ax in (xy, rz):
        ax.set_facecolor(background)
        ax.tick_params(colors=labels)
        ax.xaxis.label.set_color(labels)
        ax.yaxis.label.set_color(labels)
        for spine in ax.spines.values():
            spine.set_color(grid)
        ax.grid(color=grid, alpha=0.45, linewidth=0.7)
    for surface in geometry()["surfaces"]:
        if surface["kind"] != "cylinder":
            continue
        radius, half_length = surface["radius_m"], surface["half_length_m"]
        xy.add_patch(Circle((0, 0), radius, fill=False, color=grid, linewidth=0.85))
        rz.plot([-half_length, half_length], [radius, radius], color=grid, linewidth=0.85)
    for muon in sorted(muons, key=lambda row: row["charge"]):
        charge = muon["charge"]
        color = "#fb9d79" if charge < 0 else "#5fe4d2"
        label = rf"$\mu^{'-' if charge < 0 else '+'}$  $p_T$ = {muon['pt']:.1f} GeV/c"
        vector = FourVector.from_pt_eta_phi_mass(
            *(muon[key] for key in ("pt", "eta", "phi", "mass"))
        )
        state = TrackState((0, 0, 0), vector, charge)
        x, y, z = zip(*trajectory(state)["points"], strict=True)
        xy.plot(x, y, color=color, linewidth=2.3, label=label)
        rz.plot(
            z, [math.hypot(a, b) for a, b in zip(x, y, strict=True)], color=color, linewidth=2.3
        )
    for ax in (xy, rz):
        ax.scatter([0], [0], s=20, color="white", zorder=5)
    xy.set(xlim=(-3.2, 3.2), ylim=(-3.2, 3.2), aspect="equal", xlabel="x (m)", ylabel="y (m)")
    rz.set(xlim=(-6.6, 6.6), ylim=(-0.1, 3.2), xlabel="z (m)", ylabel="Transverse radius (m)")
    xy.set_title("Transverse projection", color=labels)
    rz.set_title("Longitudinal projection", color=labels)
    xy.legend(loc="upper right", labelcolor=labels, facecolor=background, edgecolor=grid)
    fig.suptitle(rf"PYTHIA8 + DELPHES dimuon   ·   $m_{{\mu\mu}}$ = {mass:.2f} GeV", color=labels)
    fig.savefig(ROOT / "docs/assets/paper-simulated-dimuon.png", dpi=190)
    plt.close(fig)
    print(f"Rendered DELPHES fixture entry {ENTRY}: {mass:.6f} GeV")


if __name__ == "__main__":
    main()
