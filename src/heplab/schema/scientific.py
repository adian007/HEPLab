"""Strict scientific v1 interchange. Requires the serve extra, independent of event I/O."""

from __future__ import annotations

import hashlib
import json
import math
import struct
from typing import Annotated, Literal, Self

from pydantic import BaseModel, ConfigDict, Field, TypeAdapter, model_validator

Text = Annotated[str, Field(min_length=1)]
Vector = tuple[float, float, float]
Digest = Annotated[str, Field(pattern="^[a-f0-9]{64}$")]


class Contract(BaseModel):
    model_config = ConfigDict(extra="forbid", strict=True, allow_inf_nan=False)
    version: Literal[1]


class ParticleDefinition(Contract):
    pdg_id: int
    name: Text
    mass_gev_c2: float = Field(ge=0)
    charge_e: float
    lifetime_s: float | None = Field(gt=0)
    decay_modes: list[Text]
    capabilities: list[Text]
    reference: Text


class ParticleState(Contract):
    pdg_id: int
    position_m: Vector
    momentum_gev_c: Vector
    time_ns: float = Field(ge=0)


class SimulationConfig(Contract):
    """Uniform-field transverse muon experiment, initial momentum along +x."""

    model: Literal["uniform-muon-v1"]
    pt_gev_c: float = Field(ge=0.1, le=1000)
    bz_t: float = Field(ge=-10, le=10)
    charge_e: Literal[-1, 1]
    path_m: float = Field(gt=0, le=20)
    intervals: int = Field(ge=2, le=2048)

    def digest(self) -> str:
        payload = struct.pack(
            ">ddidI", self.pt_gev_c, self.bz_t, self.charge_e, self.path_m, self.intervals
        )
        return hashlib.sha256(self.model.encode() + payload).hexdigest()


class RunProvenance(Contract):
    model: Text
    backend: Text
    units: dict[Text, Text] = Field(min_length=1)
    numerical_settings: dict[Text, Text | int | float] = Field(min_length=1)
    config_sha256: Digest
    validation: Literal["unverified", "tested", "validated", "calibrated", "failed"]
    seed: int | None = Field(ge=0)
    sources: list[Text] = Field(min_length=1)
    limitations: list[Text] = Field(min_length=1)


class Result(Contract):
    provenance: RunProvenance


class TrajectoryResult(Result):
    config: SimulationConfig
    points_m: list[Vector] = Field(min_length=3, max_length=2049)
    flight_ns: float = Field(gt=0)
    radius_m: float | None = Field(gt=0)
    max_momentum_drift_gev_c: float = Field(ge=0)

    @model_validator(mode="after")
    def check_config(self) -> Self:
        if (
            len(self.points_m) != self.config.intervals + 1
            or self.provenance.model != self.config.model
            or self.config.digest() != self.provenance.config_sha256
            or (self.radius_m is None) != (self.config.bz_t == 0)
        ):
            raise ValueError("trajectory and configuration disagree")
        return self


class DetectorResponse(Result):
    object_id: int = Field(ge=0)
    accepted: bool
    deposit_gev: float = Field(ge=0)


class UncertaintyModel(Contract):
    method: Literal["event_sumw2", "event_jacobian", "systematic"]
    covariance: list[list[float]] = Field(min_length=1, max_length=2048)

    @model_validator(mode="after")
    def check_matrix(self) -> Self:
        a = self.covariance
        if any(len(row) != len(a) for row in a):
            raise ValueError("expected square covariance")
        for i, row in enumerate(a):
            if row[i] < 0 or any(
                not math.isclose(x, a[j][i], abs_tol=1e-14) for j, x in enumerate(row)
            ):
                raise ValueError("negative variance or asymmetric covariance")
        return self


class HistogramResult(Result):
    edges: list[float]
    counts: list[float]
    uncertainty: UncertaintyModel

    @model_validator(mode="after")
    def check_bins(self) -> Self:
        if (
            len(self.edges) != len(self.counts) + 1
            or len(self.uncertainty.covariance) != len(self.counts)
            or any(x >= y for x, y in zip(self.edges[:-1], self.edges[1:], strict=True))
        ):
            raise ValueError("inconsistent histogram")
        return self


class AnalysisResult(Result):
    observable: Text
    values: list[float]
    histograms: list[HistogramResult]


class ValidationReport(Result):
    criterion: Text
    residual: float
    tolerance: float = Field(ge=0)
    passed: bool

    @model_validator(mode="after")
    def check_gate(self) -> Self:
        if self.passed != (abs(self.residual) <= self.tolerance):
            raise ValueError("inconsistent absolute tolerance decision")
        return self


class ExperimentPackage(Contract):
    title: Text
    config: SimulationConfig
    result: TrajectoryResult | None

    @model_validator(mode="after")
    def check_replay(self) -> Self:
        if self.result and self.result.config != self.config:
            raise ValueError("experiment and trajectory disagree")
        return self


SCIENTIFIC = TypeAdapter(
    ParticleDefinition
    | ParticleState
    | SimulationConfig
    | RunProvenance
    | TrajectoryResult
    | DetectorResponse
    | UncertaintyModel
    | HistogramResult
    | AnalysisResult
    | ValidationReport
    | ExperimentPackage
)


def read_artifact(payload: bytes | str):
    """Pass through existing unversioned analysis artifacts without inventing provenance."""
    data = json.loads(payload)
    if isinstance(data, dict) and "version" not in data and "analysis" in data:
        return data
    return SCIENTIFIC.validate_json(payload)


def schema() -> dict:
    return {
        "$schema": "https://json-schema.org/draft/2020-12/schema",
        "$id": "https://heplab.invalid/scientific-v1.schema.json",
        **SCIENTIFIC.json_schema(),
    }
