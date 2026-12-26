"""Plot RK4 convergence against a closed-form orbit and check the OAE domain."""

from __future__ import annotations

import argparse
import json
import math
from pathlib import Path

import numpy as np
from scipy.integrate import solve_ivp

from heplab.physics.cms_field import _rk4_step, trace_tracker, tracker_field
from heplab.physics.constants import CURVATURE_GEV_T_METRES, MUON_MASS_GEV
from heplab.physics.curvature import curvature_sweep
from heplab.physics.reference import FourVector, TrackState, propagate_uniform_bz


def verify() -> dict:
    # x'=ux, y'=uy, ux'=omega*uy, uy'=-omega*ux at unit speed.
    # The exact endpoint is (sin(omega*s), cos(omega*s)-1)/omega.
    omega = 2.0
    oracle = math.sin(omega) / omega, (math.cos(omega) - 1) / omega

    def derivative(y):
        return [y[2], y[3], omega * y[3], -omega * y[2]]

    sweep = []
    for number_steps in (8, 16, 32, 64, 128, 256):
        y = [0.0, 0.0, 1.0, 0.0]
        h = 1 / number_steps
        max_drift = 0.0
        for _ in range(number_steps):
            y = _rk4_step(y, h, derivative)
            max_drift = max(max_drift, abs(math.hypot(*y[2:]) - 1.0))
        sweep.append(
            {"step_m": h, "endpoint_error_m": math.dist(y[:2], oracle), "max_norm_drift": max_drift}
        )
    slope = float(
        np.polyfit(
            np.log([r["step_m"] for r in sweep]), np.log([r["endpoint_error_m"] for r in sweep]), 1
        )[0]
    )
    if not 3.9 <= slope <= 4.1:
        raise ValueError(f"expected fourth-order RK4 convergence, got {slope:.4f}")

    oae = []
    for momentum in (1.0, 20.0, 100.0):
        for eta in (-2.2, 0.0, 2.2):
            for charge in (-1.0, 1.0):
                pt = momentum / math.cosh(eta)
                vector = FourVector(
                    math.hypot(momentum, MUON_MASS_GEV), pt, 0.0, pt * math.sinh(eta)
                )
                state = TrackState((0.0, 0.0, 0.0), vector, charge)
                trace = trace_tracker(state, 1.0, 0.005)

                def rhs(_s, y, charge=charge):
                    u = y[3:] / np.linalg.norm(y[3:])
                    field = tracker_field(y[:3].tolist())
                    return np.r_[u, CURVATURE_GEV_T_METRES * charge * np.cross(u, field)]

                solution = solve_ivp(
                    rhs,
                    (0, trace["actual_path_m"]),
                    [0, 0, 0, vector.px, 0, vector.pz],
                    method="DOP853",
                    rtol=1e-13,
                    atol=1e-14,
                    max_step=0.0025,
                )
                if not solution.success:
                    raise ValueError(solution.message)
                delta = math.dist(trace["state"]["position"], solution.y[:3, -1])
                if delta > 1e-10:
                    raise ValueError(f"OAE integration endpoint error {delta:.3g} m")
                oae.append(
                    {
                        "momentum_gev_c": momentum,
                        "eta": eta,
                        "charge_e": charge,
                        "path_m": trace["actual_path_m"],
                        "endpoint_error_m": delta,
                        "pre_renormalization_drift": trace["max_relative_momentum_drift"],
                    }
                )

    vector = FourVector(math.hypot(5, MUON_MASS_GEV), 5, 0, 0)
    positive = TrackState((0, 0, 0), vector, 1)
    negative = TrackState((0, 0, 0), vector, -1)
    a = propagate_uniform_bz(positive, 1.0, 3.8).position
    b = propagate_uniform_bz(negative, 1.0, 3.8).position
    reversal = math.dist(a, (b[0], -b[1], b[2]))
    zero = math.dist(propagate_uniform_bz(positive, 1.0, 0.0).position, (1, 0, 0))
    if max(reversal, zero) > 1e-14:
        raise ValueError("uniform-field symmetry or straight-line check failed")
    boundary = curvature_sweep(path_length_m=4, momenta_gev_c=(5,), fields_t=(3.8,), charges_e=(1,))
    stop = boundary["tracker_oae_reference"][0]
    if stop["termination"] != "field_validity_boundary" or not 0 < stop["actual_path_m"] < 4:
        raise ValueError("OAE track must terminate at its validity boundary")
    matched = propagate_uniform_bz(positive, stop["actual_path_m"], 3.8).position
    if not math.isclose(
        math.dist(stop["endpoint_m"], matched), stop["difference_from_uniform_3_8t_endpoint_m"]
    ):
        raise ValueError("OAE and uniform comparison used different path lengths")
    return {
        "schema": "heplab-curvature-verification-v1",
        "observed_order": slope,
        "uniform_sweep": sweep,
        "oae_integration": oae,
        "boundary_stop": stop,
        "charge_reversal_error_m": reversal,
        "zero_field_error_m": zero,
    }


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--plot", type=Path, help="optional PNG destination")
    args = parser.parse_args()
    report = verify()
    if args.plot:
        import matplotlib.pyplot as plt

        rows = report["uniform_sweep"]
        steps = [row["step_m"] for row in rows]
        errors = [row["endpoint_error_m"] for row in rows]
        fig, ax = plt.subplots(figsize=(7, 4.4), layout="constrained")
        ax.loglog(steps, errors, "o-", label=f"RK4, observed slope {report['observed_order']:.3f}")
        ax.loglog(
            steps,
            [errors[0] * (h / steps[0]) ** 4 for h in steps],
            "--",
            label="Fourth-order slope",
        )
        ax.set(
            title="Uniform-field orbit convergence",
            xlabel="Step length (m)",
            ylabel="Endpoint error (m)",
        )
        ax.grid(True, which="both", alpha=0.25)
        ax.legend()
        args.plot.parent.mkdir(parents=True, exist_ok=True)
        fig.savefig(args.plot, dpi=160)
    print(json.dumps(report, indent=2, allow_nan=False))


if __name__ == "__main__":
    main()
