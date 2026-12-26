"""Compare low-mass fits on a reserved CMS file and run seeded injection trials."""

from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path

import numpy as np
import yaml
from iminuit import Minuit
from scipy.special import ndtr

from heplab.io.xrootd import _retry
from tools.build_cms_resonance_validation import (
    CERTIFICATION,
    DATASET_MANIFEST,
    RESONANCES,
    ROOT,
    extract_pairs,
    fit_peak,
    verify_source,
)

SPEC_PATH = ROOT / "manifests/reference/upsilon-holdout-v1.json"
FROZEN_PAIRS = ROOT / "src/heplab/data/reference/cms-resonance-selected-pairs-v2.json"
STATES = ("upsilon_1s", "upsilon_2s", "upsilon_3s")


def expected_bins(edges, means, width, yields, background_yield, slope):
    signal = ndtr((edges[:, None] - means) / width)
    fractions = np.diff(signal, axis=0) / (signal[-1] - signal[0])
    offset = edges - edges[0]
    if abs(slope) < 1e-8:
        background = np.diff(edges) / offset[-1]
    else:
        background = np.diff(np.expm1(slope * offset)) / np.expm1(slope * offset[-1])
    return fractions @ yields + background_yield * background


def fit_binned(counts, edges, reference, mean_bounds, spec, minimum, *, flat_background=False):
    """Extended Poisson likelihood, with individually free means and a shared width."""
    entries = int(np.sum(counts))
    if entries < minimum:
        return {"entries": entries, "status": "insufficient_entries"}
    n = len(reference)
    names = [f"mean{i}" for i in range(n)] + ["width"] + [f"yield{i}" for i in range(n)]
    names += ["background_yield", "slope"]

    def objective(*p):
        expectation = expected_bins(edges, np.array(p[:n]), p[n], p[n + 1 : 2 * n + 1], *p[-2:])
        expectation = np.maximum(expectation, 1e-100)
        return float(np.sum(expectation - counts * np.log(expectation)))

    initial = [*reference, 0.075, *([0.35 * entries / n] * n), 0.65 * entries, 0.0]
    fit = Minuit(objective, *initial, name=names)
    fit.errordef = Minuit.LIKELIHOOD
    fit.limits = [
        *mean_bounds,
        spec["signal_width_bounds_gev"],
        *([(0, entries * 2)] * (n + 1)),
        spec["background_slope_bounds_per_gev"],
    ]
    if flat_background:
        fit.fixed["slope"] = True
    fit.migrad(ncall=5000)
    fit.hesse()
    scale = max(float(fit.fmin.edm_goal), 1e-12)
    parameters_at_bounds = [
        name
        for name in names
        if min(fit.values[name] - fit.limits[name][0], fit.limits[name][1] - fit.values[name])
        <= 1e-4 * (fit.limits[name][1] - fit.limits[name][0])
    ]
    status = (
        "fit_ok"
        if (
            fit.valid
            and fit.fmin.has_accurate_covar
            and not parameters_at_bounds
            and fit.fmin.edm < 10 * scale
        )
        else "fit_diagnostic_failure"
    )
    peaks = [
        {
            "mean_gev": float(fit.values[f"mean{i}"]),
            "error_gev": float(fit.errors[f"mean{i}"]),
            "residual_gev": float(fit.values[f"mean{i}"] - mass),
        }
        for i, mass in enumerate(reference)
    ]
    return {
        "entries": entries,
        "status": status,
        "peaks": peaks,
        "width_gev": float(fit.values["width"]),
        "parameters_at_bounds": parameters_at_bounds,
        "migrad_valid": bool(fit.valid),
        "accurate_covariance": bool(fit.fmin.has_accurate_covar),
    }


def histogram(masses, window, width):
    edges = np.linspace(*window, round((window[1] - window[0]) / width) + 1)
    return np.histogram(masses, bins=edges)[0], edges


def injection_study(spec, edges, reference, bounds):
    truth = reference + np.array(spec["synthetic_mean_offsets_gev"])
    yields = spec["synthetic_expected_counts"]
    expectation = expected_bins(
        edges,
        truth,
        spec["synthetic_signal_width_gev"],
        yields[:3],
        yields[3],
        spec["synthetic_background_slope_per_gev"],
    )
    rng = np.random.default_rng(spec["synthetic_seed"])
    trials = spec["synthetic_trials"]
    residuals = [[] for _ in truth]
    covers = np.zeros(len(truth), dtype=int)
    bound_hits = 0
    valid = 0
    for _ in range(trials):
        fit = fit_binned(
            rng.poisson(expectation), edges, reference, bounds, spec, spec["minimum_joint_entries"]
        )
        bound_hits += bool(fit.get("parameters_at_bounds"))
        if fit["status"] != "fit_ok":
            continue
        valid += 1
        for i, (peak, target) in enumerate(zip(fit["peaks"], truth, strict=True)):
            residual = peak["mean_gev"] - target
            residuals[i].append(residual)
            covers[i] += abs(residual) <= 1.96 * peak["error_gev"]
    return {
        "trials": trials,
        "seed": spec["synthetic_seed"],
        "valid_fits": valid,
        "bound_hits": bound_hits,
        "peaks": [
            {
                "state": name,
                "injected_mean_gev": float(target),
                "mean_bias_gev": float(np.mean(values)) if values else None,
                "nominal_95_percent_wald_coverage": float(covered / valid) if valid else None,
            }
            for name, target, values, covered in zip(STATES, truth, residuals, covers, strict=True)
        ],
        "scope": (
            "Poisson injections drawn from the fitted model family. "
            "Coverage is conditional on valid fits."
        ),
    }


def identity(row):
    return row["run"], row["luminosity_block"], row["event"]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input", type=Path, help="local copy of the reserved ROOT file")
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    specification_bytes = SPEC_PATH.read_bytes()
    spec = json.loads(specification_bytes)
    dataset = yaml.safe_load(DATASET_MANIFEST.read_text(encoding="utf-8"))
    file = next(row for row in dataset["files"] if row["filename"] == spec["catalog_filename"])
    if dataset["record"] != spec["record"] or file["filename"] == spec["development_filename"]:
        raise ValueError("holdout must be a distinct catalog file")
    source = args.input or file["url"]
    receipt = verify_source(
        source, {"source_size_bytes": file["size_bytes"], "declared_adler32": file["adler32"]}
    )
    rows, counts = _retry(lambda: extract_pairs(source, spec["entry_start"], spec["entry_stop"]))
    if counts["entries_read"] != spec["entry_stop"] - spec["entry_start"]:
        raise ValueError("did not read the complete reserved entry range")
    development = {identity(row) for row in json.loads(FROZEN_PAIRS.read_bytes())}
    holdout = {identity(row) for row in rows}
    overlap = development & holdout
    if overlap:
        raise ValueError(f"{len(overlap)} selected event IDs overlap the development fixture")

    # The extractor repeats the same Upsilon candidate under three state labels.
    candidates = [row for row in rows if row["resonance"] == STATES[0]]
    if len(candidates) != len({identity(row) for row in candidates}):
        raise ValueError("duplicate Upsilon event in the reserved slice")
    masses = np.array([row["mass_gev"] for row in candidates])
    reference = np.array(spec["reference_mass_gev"])
    joint_counts, edges = histogram(masses, spec["fit_window_gev"], spec["bin_width_gev"])
    offsets = spec["joint_mean_offset_limit_gev"]
    bounds = [(mass - offsets, mass + offsets) for mass in reference]
    joint = fit_binned(joint_counts, edges, reference, bounds, spec, spec["minimum_joint_entries"])
    single = {}
    for i, name in enumerate(STATES):
        window = RESONANCES[name]["window_gev"]
        binned_counts, binned_edges = histogram(masses, window, spec["bin_width_gev"])
        single[name] = {
            "reference_gev": float(reference[i]),
            "window_gev": window,
            "original_unbinned": fit_peak(masses, tuple(window)),
            "binned_baseline": fit_binned(
                binned_counts,
                binned_edges,
                reference[i : i + 1],
                [
                    (
                        window[0] + 0.15 * (window[1] - window[0]),
                        window[1] - 0.15 * (window[1] - window[0]),
                    )
                ],
                spec,
                spec["minimum_single_peak_entries"],
            ),
        }
    for peak, tolerance in zip(
        joint.get("peaks", []), spec["mass_tolerance_gev"], strict=bool(joint.get("peaks"))
    ):
        peak["within_reference_tolerance"] = abs(peak["residual_gev"]) <= tolerance
        peak["reference_tolerance_gev"] = tolerance
    report = {
        "schema": "heplab-upsilon-holdout-report-v1",
        "classification": "exploratory separate-file reference comparison",
        "spec_sha256": hashlib.sha256(specification_bytes).hexdigest(),
        "source": file,
        "source_integrity": receipt,
        "certification_sha256": hashlib.sha256(CERTIFICATION.read_bytes()).hexdigest(),
        "development_pairs_sha256": hashlib.sha256(FROZEN_PAIRS.read_bytes()).hexdigest(),
        "cutflow": counts,
        "selected_event_id_overlap": len(overlap),
        "selected_run_lumi_coverage": {
            str(run): len({lumi for r, lumi, _ in holdout if r == run})
            for run in sorted({r for r, _, _ in holdout})
        },
        "joint_fit": joint,
        "single_peak_comparison": single,
        "injections": injection_study(spec, edges, reference, bounds),
        "scope": spec["scope"],
    }
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(report, indent=2, allow_nan=False) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
