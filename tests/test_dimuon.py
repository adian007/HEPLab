import json
import math
from pathlib import Path

import pytest

from heplab.analyses.dimuon.run import process
from heplab.cli import main
from heplab.physics import invariant_mass


def _event(number, charge, phi):
    return {
        "EventInfo": {"event": number, "is_data": True, "weight": 1.0},
        "Muon": [
            {
                "pt": 45.6,
                "eta": 0.0,
                "phi": phi,
                "mass": 0.105658,
                "charge": charge,
                "iso": 0.01,
                "quality_flags": 1,
            },
            {
                "pt": 45.6,
                "eta": 0.0,
                "phi": phi + 3.141592653589793,
                "mass": 0.105658,
                "charge": -charge,
                "iso": 0.01,
                "quality_flags": 1,
            },
        ],
        "MET": {"pt": 0, "phi": 0},
    }


def test_invariant_mass_z_pair():
    first = {"pt": 45.6, "eta": 0, "phi": 0, "mass": 0.105658}
    second = {"pt": 45.6, "eta": 0, "phi": 3.141592653589793, "mass": 0.105658}
    assert abs(invariant_mass(first, second) - 91.2) < 0.1


def test_dimuon_selection_and_cutflow():
    config = {
        "selection": {
            "muons": {"min_pt": 25, "max_abs_eta": 2.4, "max_rel_iso": 0.15, "min_n": 2},
            "pairs": {"require_opposite_charge": True, "mass_window": [60, 120]},
        },
        "binning": {"dimuon_mass": {"range": [0, 200], "bins": 20}},
    }
    result = process([_event(1, 1, 0)], config)
    assert result["cutflow"]["all"] == 1
    assert result["cutflow"]["mass_window"] == 1
    assert result["histogram"]["entries"] == 1


@pytest.mark.parametrize("alternative_pt", [30.0, 70.0])
def test_measurement_ranks_pairs_before_mass_cut_and_breaks_ties_by_input_order(alternative_pt):
    event = _event(1, 1, 0)
    event["EventInfo"].update(certified=True, certification_sha256="a" * 64)
    event["Trigger"] = {"names": ["HLT_Test"], "fired": [True], "source": "recorded"}
    first, second = event["Muon"]
    first.update(pt=70.0, quality_flags=True)
    second.update(pt=70.0, quality_flags=True)
    angle = math.pi if alternative_pt == 30.0 else math.pi / 2
    alternative = dict(second, pt=alternative_pt, phi=angle)
    assert 60 < invariant_mass(first, alternative) < 120 < invariant_mass(first, second)
    event["Muon"].append(alternative)
    result = process(
        [event],
        {
            "validation": {"mode": "measurement"},
            "trigger": {"paths": ["HLT_Test"]},
            "selection": {"pairs": {"mass_window": [60, 120]}},
        },
    )
    assert result["candidate_policy"] == "highest_sum_pt"
    assert result["cutflow"]["opposite_charge_pair"] == 1
    assert result["cutflow"]["mass_window"] == 0


@pytest.mark.parametrize(
    "overrides",
    [
        {
            "candidate_policy": "closest_to_reference_mass",
            "selection": {"pairs": {"reference_mass": 91.2}},
        },
        {"candidate_policy": "all_pairs"},
        {"selection": {"pairs": {"require_opposite_charge": False}}},
    ],
)
def test_measurement_rejects_other_pair_policies(overrides):
    with pytest.raises(ValueError, match="mass-independent"):
        process(
            [],
            {
                "validation": {"mode": "measurement"},
                "trigger": {"paths": ["HLT_Test"]},
                **overrides,
            },
        )


def test_cli_json_to_artifact(tmp_path, capsys):
    source = Path(__file__).resolve().parents[1] / "examples" / "dimuon" / "synthetic-events.json"
    output = tmp_path / "result.json"
    args = ["run", "dimuon", "--simulation", "--input", str(source), "--output", str(output)]
    assert main(args) == 0
    result = json.loads(output.read_text(encoding="utf-8"))
    assert result["cutflow"]["all"] == 3
    assert result["cutflow"]["selected_muons"] == 2
    assert result["histogram"]["entries"] == 1
    assert result["masses"] == pytest.approx([91.2], abs=0.001)
    assert result["provenance"]["schema_version"] == 1
    assert "Artifact:" in capsys.readouterr().out
