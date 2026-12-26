import math

import numpy as np
import pytest

from heplab.analyses.closure import normalized_shape
from heplab.analyses.dimuon.run import process
from heplab.sim import toy_smear


@pytest.mark.parametrize(
    "events",
    [
        [[2, 0]],
        [[1, 0], [0, 1]],
        [[2, 0], [0, 1]],
        [[2, 0], [0, -1]],
        [[1, 1]],
        [[2, 1], [0, 1]],
        [[2, 2], [0, -1], [1, 0]],
    ],
)
def test_event_shape_matches_jacobian(events):
    v = np.array(events)
    clusters = [{"bins": [0] * a + [1] * b, "weight": 1} for a, b in events if a and b]
    hist = {
        "edges": [0, 1, 2],
        "counts": v.sum(axis=0),
        "sumw2": np.array([[a, b] if a and b else [a * a, b * b] for a, b in events]).sum(axis=0),
        "event_sumw2": (v * v).sum(axis=0),
        "event_clusters_v1": clusters,
    }
    p, cov = normalized_shape(hist, len(clusters))
    j = (np.eye(2) - p[:, None]) / v.sum()
    np.testing.assert_allclose(cov, j @ v.T @ v @ j.T, atol=1e-15)
    np.testing.assert_allclose(cov.sum(axis=0), 0, atol=1e-15)


@pytest.mark.parametrize("counts", [[0, 0], [1, -1], [-2, 1], [math.inf, 1], [math.nan, 1]])
def test_invalid_normalization(counts):
    with pytest.raises(ValueError):
        normalized_shape({"counts": counts, "sumw2": [1, 1], "edges": [0, 1, 2]})


def test_clustered_artifact_roundtrip_and_missing_ledger():
    muon = dict(pt=45.0, eta=0.0, phi=0.0, mass=0.105, charge=1, iso=0.01, quality_flags=True)
    sample = {
        "EventInfo": {"event": 1, "weight": 2.0, "is_data": False},
        "Muon": [muon, dict(muon, pt=37.0), dict(muon, phi=math.pi, charge=-1)],
    }
    result = process([sample], {})
    hist = result["histogram"]
    assert len(set(hist["event_clusters_v1"][0]["bins"])) == 2
    _, cov = normalized_shape(hist, result["multi_candidate_events"])
    np.testing.assert_allclose(cov, 0, atol=1e-15)
    hist.pop("event_clusters_v1")
    with pytest.raises(ValueError, match="cross-bin"):
        normalized_shape(hist, 1)


def test_mean_preserving_response_metadata_and_moments():
    sample = {"EventInfo": {"event": 42}, "Muon": [{"pt": 1.0}] * 8000}
    result = toy_smear([sample], relative_pt_resolution=0.2, seed=17)[0]
    info = result["Simulation"]
    assert info["model"] == "educational-lognormal-v1"
    assert info["pt_response"] == "mean-preserving lognormal multiplier"
    assert info["relative_pt_resolution"] == 0.2 and info["efficiency"] == 1
    pt = np.array([obj["pt"] for obj in result["Muon"]])
    assert pt.min() > 0
    assert pt.mean() == pytest.approx(1, abs=0.012)
    assert pt.std() == pytest.approx(0.2, abs=0.01)
    assert sample["Muon"][0]["pt"] == 1
