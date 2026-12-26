"""Small real-source ROOT projections compared to a separate native-leaf oracle."""

import json
from pathlib import Path

import pytest

from heplab.analyses.dimuon.run import process
from heplab.io.provenance import file_hash
from heplab.readers import delphes, nanoaod

GOLDEN = Path(__file__).with_name("golden")


@pytest.mark.parametrize("kind", ["nanoaod", "delphes"])
def test_real_source_reader_projection(kind):
    pytest.importorskip("uproot")
    oracle = json.loads((GOLDEN / "reader-oracle.json").read_text(encoding="utf-8"))[kind]
    source = GOLDEN / f"{kind}_sample.root"
    assert file_hash(source) == oracle["sha256"]
    rows = list(
        nanoaod.read_events(source, source_id="golden")
        if kind == "nanoaod"
        else delphes.read_events(source, source_id="golden", step_size=3)
    )
    for index, (row, expected) in enumerate(zip(rows, oracle["events"], strict=True)):
        info = row["EventInfo"]
        assert info["source_entry"] == index and info["source_id"] == "golden"
        assert [info[k] for k in ("run", "luminosity_block", "event")] == expected["identity"]
        assert info["weight"] == pytest.approx(expected["weight"])
        for muon, expected_muon in zip(row["Muon"], expected["muons"], strict=True):
            values = [muon[k] for k in ("pt", "eta", "phi", "mass", "charge", "iso")]
            assert values == pytest.approx(expected_muon, abs=1e-7)

    result = process(
        rows,
        {
            "candidate_policy": "highest_sum_pt",
            "selection": {"muons": {"min_pt": 20}, "pairs": {"mass_window": [60, 120]}},
        },
    )
    assert all(result["cutflow"][k] == v for k, v in oracle["cutflow"].items())
    assert result["masses"] == pytest.approx(oracle["masses_gev"], abs=1e-6)
    assert result["cutflow_weighted"]["mass_window"]["sumw"] == pytest.approx(
        oracle["passing_sumw"]
    )
