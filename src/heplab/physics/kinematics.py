"""Physics-level kinematic helpers shared by analyses and calibration code."""

from __future__ import annotations

import math
from collections.abc import Iterable

from .reference import FourVector


def select_candidate_index(transverse_momenta: Iterable[tuple[float, float]]) -> int | None:
    """Rank pairs by scalar pT sum, preserving input order on ties."""
    candidates = tuple(tuple(pair) for pair in transverse_momenta)
    if not candidates:
        return None
    if any(
        len(pair) != 2 or any(not math.isfinite(value) or value < 0 for value in pair)
        for pair in candidates
    ):
        raise ValueError("candidate pT values must be finite and nonnegative")
    return max(range(len(candidates)), key=lambda index: (sum(candidates[index]), -index))


def invariant_mass(first: dict, second: dict) -> float:
    """Return the physical invariant mass of two pt/eta/phi/mass records in GeV."""
    vectors = [
        FourVector.from_pt_eta_phi_mass(*(float(obj[key]) for key in ("pt", "eta", "phi", "mass")))
        for obj in (first, second)
    ]
    return (vectors[0] + vectors[1]).physical_mass
