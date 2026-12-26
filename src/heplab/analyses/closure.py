"""Compatible shape comparison with finite normalization and ratio uncertainty.

This is a statistical comparison, not truth-based efficiency calibration.
"""

from __future__ import annotations

import json
import math
from pathlib import Path


def normalized_shape(histogram: dict, multi_candidate_events: int = 0):
    """Compute J C J.T for independent events, with repeated bin indices allowed."""
    import numpy as np

    y = np.asarray(histogram["counts"], dtype=float)
    variance = np.asarray(histogram["sumw2"], dtype=float)
    diagonal = np.asarray(histogram.get("event_sumw2", variance), dtype=float)
    if (
        y.ndim != 1
        or not 0 < y.size <= 2048
        or variance.shape != y.shape
        or diagonal.shape != y.shape
        or y.size != len(histogram["edges"]) - 1
        or not all(np.isfinite(a).all() for a in (y, variance, diagonal))
        or np.any(variance < 0)
        or np.any(diagonal < 0)
    ):
        raise ValueError("invalid histogram or dense covariance budget exceeded")
    total = y.sum()
    if not np.isfinite(total) or total <= 0:
        raise ValueError("invalid/nonpositive normalized comparison population")
    clusters = histogram.get("event_clusters_v1", [])
    if (
        type(multi_candidate_events) is not int
        or not isinstance(clusters, list)
        or len(clusters) != multi_candidate_events
        or (clusters and "event_sumw2" not in histogram)
    ):
        raise ValueError("clustered candidates require cross-bin event covariance")

    # Remove the individual sumw2 terms for clustered candidates, then add each
    # event outer product. Legacy single-candidate histograms need no ledger.
    singles = variance.copy()
    raw = np.zeros((y.size, y.size))
    for cluster in clusters:
        if not isinstance(cluster, dict):
            raise ValueError("invalid event cluster")
        bins, weight = cluster.get("bins"), cluster.get("weight")
        if (
            not isinstance(bins, list)
            or isinstance(weight, bool)
            or not isinstance(weight, (float, int))
            or not math.isfinite(weight)
            or any(type(i) is not int or not 0 <= i < y.size for i in bins)
        ):
            raise ValueError("invalid event cluster")
        if not bins:
            continue
        indices, multiplicity = np.unique(bins, return_counts=True)
        v = multiplicity * float(weight)
        singles[indices] -= v * weight
        raw[np.ix_(indices, indices)] += np.outer(v, v)
    if np.any(singles < -1e-10 * variance):
        raise ValueError("cluster weights exceed candidate variance")
    raw[np.diag_indices(y.size)] += np.maximum(singles, 0)
    if not np.allclose(raw.diagonal(), diagonal, rtol=1e-10, atol=0):
        raise ValueError("inconsistent event variance")
    p = y / total
    # Expand the two rank-one updates in J C J.T to avoid a cubic product.
    row = raw.sum(axis=1)
    cross = np.outer(p, row)
    cov = (raw - cross - cross.T + np.outer(p, p) * row.sum()) / total / total
    if not np.isfinite(cov).all():
        raise ValueError("normalized covariance overflow")
    return p, cov


def compare(data_path: str | Path, sim_path: str | Path) -> dict:
    data = json.loads(Path(data_path).read_text(encoding="utf8"))
    sim = json.loads(Path(sim_path).read_text(encoding="utf8"))
    left, right = data["histogram"], sim["histogram"]
    for key in ("observable", "units", "edges"):
        if key not in left or left[key] != right.get(key):
            raise ValueError(f"incompatible or missing comparison {key}")
    for key in ("analysis_config_sha256", "candidate_policy", "semantics"):
        if key not in data or data[key] != sim.get(key):
            raise ValueError(f"incompatible or missing comparison {key}")
    if data.get("data_kind") != "data" or sim.get("data_kind") != "simulation":
        raise ValueError("comparison requires declared data and simulation artifacts")
    if data["semantics"].get("muon_iso") == ["unknown"]:
        raise ValueError("comparison requires known isolation definitions")
    d, dcov = normalized_shape(left, data.get("multi_candidate_events", 0))
    s, scov = normalized_shape(right, sim.get("multi_candidate_events", 0))
    ratio: list[float | None] = []
    ratio_variance: list[float | None] = []
    for i, (a, b) in enumerate(zip(d, s, strict=True)):
        if a == 0:
            ratio.append(None)
            ratio_variance.append(None)
        else:
            ratio.append(float(b / a))
            variance = float(scov[i, i] / a**2 + b**2 * dcov[i, i] / a**4)
            if not math.isfinite(variance):
                raise ValueError("comparison variance overflow")
            ratio_variance.append(max(0.0, variance))
    return {
        "comparison": "normalized_shape",
        "validation": "unvalidated",
        "data_artifact": str(data_path),
        "simulation_artifact": str(sim_path),
        "normalized_bin_ratio_sim_over_data": ratio,
        "ratio_variance": ratio_variance,
        "data_normalized_covariance": dcov.tolist(),
        "simulation_normalized_covariance": scov.tolist(),
        "undefined_ratio_reason": "zero data denominator",
        "assumption": "statistically independent data and MC; systematic covariance not included",
        "caveat": "Shape agreement alone does not establish detector efficiency or calibration.",
    }
