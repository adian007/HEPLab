"""Project existing ROOT samples to tiny native-branch fixtures with a separate oracle."""

from __future__ import annotations

import argparse
import hashlib
import itertools
import json
import math
from pathlib import Path

import awkward as ak
import uproot

ROOT = Path(__file__).resolve().parents[1]
GOLDEN = ROOT / "tests/golden"
ENTRIES = 12
NANO = [
    "run",
    "luminosityBlock",
    "event",
    "Muon_pt",
    "Muon_eta",
    "Muon_phi",
    "Muon_mass",
    "Muon_charge",
    "Muon_pfRelIso04_all",
    "Muon_tightId",
]
DELPHES = [
    "Event.Weight",
    "Muon.PT",
    "Muon.Eta",
    "Muon.Phi",
    "Muon.Charge",
    "Muon.IsolationVar",
    "MissingET.MET",
    "MissingET.Phi",
]


def reference_mass(first, second):
    p1, eta1, phi1, m1, *_ = first
    p2, eta2, phi2, m2, *_ = second
    z1, z2 = p1 * math.sinh(eta1), p2 * math.sinh(eta2)
    e1, e2 = math.hypot(m1, p1, z1), math.hypot(m2, p2, z2)
    mass_squared = m1 * m1 + m2 * m2 + 2 * (e1 * e2 - z1 * z2 - p1 * p2 * math.cos(phi1 - phi2))
    return math.sqrt(max(mass_squared, 0))


def project(source, shape):
    is_data = shape == "nanoaod"
    tree, names = ("Events", NANO) if is_data else ("Delphes", DELPHES)
    with uproot.open(source) as root:
        original = root[tree].arrays(names, entry_stop=ENTRIES, library="ak")
    target = GOLDEN / f"{shape}_sample.root"
    with uproot.recreate(target) as root:
        root.mktree(tree, {name: original[name] for name in names})
    expected = []
    masses = []
    eligible, opposite, passing_weight = 0, 0, 0.0
    for index, row in enumerate(ak.to_list(original)):
        if is_data:
            identity = [row[name] for name in names[:3]]
            weight = 1.0
            muons = list(zip(*(row[name] for name in names[3:9]), strict=True))
        else:
            identity = [0, 0, index]
            weight = row["Event.Weight"][0]
            muons = [
                (pt, eta, phi, 0.105658, charge, iso)
                for pt, eta, phi, charge, iso in zip(
                    *(row[name] for name in names[1:6]), strict=True
                )
            ]
        expected.append({"identity": identity, "weight": weight, "muons": muons})
        selected = [
            muon for muon in muons if muon[0] >= 20 and abs(muon[1]) <= 2.4 and 0 <= muon[5] <= 0.15
        ]
        eligible += len(selected) >= 2
        pairs = [(a, b) for a, b in itertools.combinations(selected, 2) if a[4] * b[4] == -1]
        opposite += bool(pairs)
        if pairs:
            a, b = max(pairs, key=lambda pair: pair[0][0] + pair[1][0])
            mass = reference_mass(a, b)
            if 60 <= mass < 120:
                masses.append(mass)
                passing_weight += weight
    return {
        "sha256": hashlib.sha256(target.read_bytes()).hexdigest(),
        "events": expected,
        "cutflow": {
            "all": len(original),
            "selected_muons": eligible,
            "opposite_charge_pair": opposite,
            "mass_window": len(masses),
        },
        "masses_gev": masses,
        "passing_sumw": passing_weight,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("nanoaod", type=Path)
    parser.add_argument("delphes", type=Path)
    args = parser.parse_args()
    report = {
        "schema": "heplab-reader-golden-v1",
        "momentum_and_mass_units": "GeV",
        "nanoaod": project(args.nanoaod, "nanoaod"),
        "delphes": project(args.delphes, "delphes"),
    }
    (GOLDEN / "reader-oracle.json").write_text(
        json.dumps(report, indent=2, allow_nan=False) + "\n", encoding="utf-8"
    )


if __name__ == "__main__":
    main()
