"""Generate only detector inputs and truth labels for the interactive Z lab."""

import json
from pathlib import Path

from heplab.labs import practice_events


def sample():
    return [
        [
            e["EventInfo"]["truth_process"] == "z",
            [[m[key] for key in ("pt", "eta", "phi", "mass", "charge", "iso")] for m in e["Muon"]],
        ]
        for e in practice_events(4000, seed=7)
    ]


if __name__ == "__main__":
    path = Path(__file__).resolve().parents[1] / "web/HEPLab.Web/wwwroot/assets/z-events-v1.json"
    path.write_text(
        json.dumps(sample(), separators=(",", ":"), allow_nan=False) + "\n", newline="\n"
    )
