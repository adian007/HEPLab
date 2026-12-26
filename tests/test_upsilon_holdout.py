"""Keep the separate-file evidence and the binned likelihood under test."""

import json
from pathlib import Path

import pytest

from heplab.io.provenance import file_hash

ROOT = Path(__file__).resolve().parents[1]
SPEC = ROOT / "manifests/reference/upsilon-holdout-v1.json"


def test_simultaneous_fit_recovers_noise_free_injected_means():
    np = pytest.importorskip("numpy")
    pytest.importorskip("iminuit")
    from tools.verify_upsilon_holdout import expected_bins, fit_binned

    spec = json.loads(SPEC.read_text(encoding="utf-8"))
    reference = np.asarray(spec["reference_mass_gev"])
    means = reference + spec["synthetic_mean_offsets_gev"]
    edges = np.linspace(*spec["fit_window_gev"], 81)
    yields = spec["synthetic_expected_counts"]
    counts = expected_bins(edges, means, 0.075, yields[:3], yields[3], -0.7)
    assert sum(counts) == pytest.approx(sum(yields))
    bounds = list(zip(reference - 0.13, reference + 0.13, strict=True))
    fit = fit_binned(counts, edges, reference, bounds, spec, 250)
    assert fit["status"] == "fit_ok"
    assert [peak["mean_gev"] for peak in fit["peaks"]] == pytest.approx(means, abs=0.001)


def test_cms_separate_file_report_tracks_the_manifest_without_replacing_v2():
    report = json.loads((ROOT / "docs/assets/upsilon-separate-file-v1.json").read_bytes())
    spec = json.loads(SPEC.read_bytes())
    assert report["spec_sha256"] == file_hash(SPEC)
    assert report["source"]["filename"] == spec["catalog_filename"] != spec["development_filename"]
    assert report["cutflow"]["entries_read"] == spec["entry_stop"] - spec["entry_start"]
    assert report["source_integrity"]["value"] == report["source"]["adler32"]
    assert report["selected_event_id_overlap"] == 0
    assert report["classification"].startswith("exploratory")
    assert report["joint_fit"]["peaks"][2]["within_reference_tolerance"] is False
