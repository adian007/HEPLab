"""Exploratory variations on the development split only. No scale correction."""

import hashlib
import json
from pathlib import Path

import numpy as np

from tools.verify_upsilon_holdout import FROZEN_PAIRS, SPEC_PATH, fit_binned, histogram


def training_rows(rows):
    selected = []
    seen = set()
    for row in rows:
        # The three labels are copies of one trigger-selected pair.
        if row["split"] != "training" or row["resonance"] != "upsilon_1s":
            continue
        identity = (row["run"], row["luminosity_block"], row["event"])
        if identity in seen or row["selection_population"] != "upsilon":
            raise ValueError("ambiguous training population")
        seen.add(identity)
        selected.append(row)
    return selected


def study():
    spec = json.loads(SPEC_PATH.read_bytes())
    rows = training_rows(json.loads(FROZEN_PAIRS.read_bytes()))
    reference = np.asarray(spec["reference_mass_gev"])
    limit = spec["joint_mean_offset_limit_gev"]
    bounds = [(x - limit, x + limit) for x in reference]
    results = {}
    for name, group in {
        "inclusive": rows,
        "flat_background": rows,
        "both_abs_eta_below_1p2": [r for r in rows if max(r["muon_abs_eta"]) < 1.2],
        "any_abs_eta_at_least_1p2": [r for r in rows if max(r["muon_abs_eta"]) >= 1.2],
        "both_pt_at_least_4_gev": [r for r in rows if min(r["muon_pt_gev"]) >= 4],
    }.items():
        counts, edges = histogram(
            [r["mass_gev"] for r in group], spec["fit_window_gev"], spec["bin_width_gev"]
        )
        results[name] = fit_binned(
            counts,
            edges,
            reference,
            bounds,
            spec,
            spec["minimum_joint_entries"],
            flat_background=name == "flat_background",
        )
    return {
        "schema": "upsilon-training-v1",
        "validation": "exploratory",
        "source": "CMS Open Data 30522, v2 development file, training split",
        "source_sha256": hashlib.sha256(FROZEN_PAIRS.read_bytes()).hexdigest(),
        "spec_sha256": hashlib.sha256(SPEC_PATH.read_bytes()).hexdigest(),
        "study_sha256": hashlib.sha256(Path(__file__).read_bytes()).hexdigest(),
        "training_pairs": len(rows),
        "model": "three Gaussian peaks in 1S, 2S, 3S order, shared width, exponential or flat background",
        "backend": "NumPy, SciPy and iminuit",
        "limitations": [
            "Fit errors are statistical. Overlapping variations are correlated.",
            "Trigger OR is fixed. No trigger matching, momentum correction or systematic uncertainty.",
            "Widths include selection and model effects. No new independent validation.",
        ],
        "fits": results,
    }


if __name__ == "__main__":
    print(json.dumps(study(), indent=2, allow_nan=False))
