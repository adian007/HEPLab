import json
from pathlib import Path

import pytest

pytest.importorskip("pydantic")
from heplab.schema.scientific import (  # noqa: E402
    SimulationConfig,
    UncertaintyModel,
    ValidationReport,
    read_artifact,
    schema,
)


def test_schema_matches_types_and_preserves_legacy_artifacts():
    saved = json.loads(Path("contracts/scientific-v1.schema.json").read_bytes())
    assert schema() == saved
    old = {"analysis": "dimuon", "histogram": {"counts": [3]}}
    assert read_artifact(json.dumps(old)) == old
    with pytest.raises(ValueError):
        read_artifact('{"version":2,"analysis":"dimuon"}')


def test_experiment_and_covariance_domains():
    config = dict(
        version=1,
        model="uniform-muon-v1",
        pt_gev_c=1.0,
        bz_t=2.0,
        charge_e=-1,
        path_m=4.0,
        intervals=64,
    )
    assert isinstance(read_artifact(json.dumps(config)), SimulationConfig)
    for key, value in [("pt_gev_c", 0), ("intervals", 2049), ("bz_t", float("nan"))]:
        with pytest.raises(ValueError):
            SimulationConfig.model_validate({**config, key: value})
    with pytest.raises(ValueError, match="asymmetric"):
        UncertaintyModel(version=1, method="event_sumw2", covariance=[[1.0, 1.0], [0.0, 1.0]])


def test_failed_absolute_gate_cannot_be_reported_as_passed():
    report = dict(
        version=1,
        criterion="mass",
        residual=-0.04930,
        tolerance=0.03,
        passed=False,
        provenance=dict(
            version=1,
            model="test",
            backend="fixture",
            units={"mass": "GeV"},
            numerical_settings={"method": "absolute"},
            config_sha256="a" * 64,
            validation="failed",
            seed=None,
            sources=["test fixture"],
            limitations=["test only"],
        ),
    )
    assert not ValidationReport.model_validate(report).passed
    with pytest.raises(ValueError, match="tolerance"):
        ValidationReport.model_validate({**report, "passed": True})
