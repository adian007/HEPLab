"""Render the simulated dimuon as a reproducible technical plate."""

from __future__ import annotations

from pathlib import Path

import matplotlib.pyplot as plt
import numpy as np
from matplotlib.lines import Line2D
from matplotlib.patches import Circle, Rectangle

from heplab.physics import invariant_mass
from heplab.physics.constants import CURVATURE_GEV_T_METRES
from heplab.physics.detector import geometry, trajectory
from heplab.physics.reference import FourVector, TrackState
from heplab.readers.delphes import read_events

ROOT = Path(__file__).resolve().parents[1]
ENTRY = 4
INK = "#222629"
MUTED = "#565d62"
BORE = "#9ba0a5"
TRACKER = "#5c646a"
COLORS = {-1: "#a43a22", 1: "#087062"}


def camera():
    """Return the two orthonormal axes of the projection plane."""
    normal = np.array([0.40, -0.74, 0.54])
    normal /= np.linalg.norm(normal)
    beam = np.array([0.0, 0.0, 1.0])
    horizontal = beam - np.dot(beam, normal) * normal
    horizontal /= np.linalg.norm(horizontal)
    vertical = np.cross(normal, horizontal)
    angle = np.deg2rad(8)
    return np.array(
        [
            np.cos(angle) * horizontal - np.sin(angle) * vertical,
            np.sin(angle) * horizontal + np.cos(angle) * vertical,
        ]
    )


def draw_cylinder(ax, project, surface, color):
    radius = surface["radius_m"]
    half = surface["half_length_m"]
    phi = np.linspace(0, 2 * np.pi, 181)
    x, y = radius * np.cos(phi), radius * np.sin(phi)
    for z in np.linspace(-half, half, 5):
        end = abs(z) == half
        ring = project @ np.array([x, y, np.full_like(x, z)])
        ax.plot(*ring, color=color, lw=1.05 if end else 0.65, alpha=0.9 if end else 0.42)
    for angle in np.linspace(0, 2 * np.pi, 8, endpoint=False):
        along = project @ np.array(
            [[radius * np.cos(angle)] * 2, [radius * np.sin(angle)] * 2, [-half, half]]
        )
        ax.plot(*along, color=color, lw=0.65, alpha=0.45)


def setup_projection(ax, title, limits, ticks, axis_labels):
    ax.set(xlim=limits[0], ylim=limits[1], xticks=ticks[0], yticks=ticks[1], aspect="equal")
    ax.set_xlabel(axis_labels[0], fontsize=9, labelpad=1)
    ax.set_ylabel(axis_labels[1], fontsize=9, labelpad=2)
    ax.set_title(title, loc="left", fontsize=11, fontweight="bold", pad=6)
    ax.tick_params(labelsize=8, length=3, color=MUTED, pad=2)
    for spine in ax.spines.values():
        spine.set_color("#dadcde")
    ax.grid(color="#dfe2e3", linestyle=":", linewidth=0.6)


def draw_track(ax, coordinates, color, exits_field):
    ax.plot(*coordinates, color=color, lw=1.95, solid_capstyle="round", zorder=4)
    if exits_field:
        ax.scatter(
            *coordinates[:, -1],
            s=29,
            facecolors="white",
            edgecolors=color,
            linewidths=1.2,
            zorder=5,
        )


def main() -> None:
    fixture = ROOT / "tests/golden/delphes_sample.root"
    event = next(read_events(fixture, entry_start=ENTRY, entry_stop=ENTRY + 1))
    muons = sorted(event["Muon"], key=lambda row: row["charge"])
    if len(muons) != 2 or muons[0]["charge"] * muons[1]["charge"] != -1:
        raise ValueError("paper event requires exactly one opposite-charge pair")
    mass = invariant_mass(*muons)
    detector = geometry()
    field = detector["field"]["nominal_bz_t"]
    surfaces = {s["id"]: s for s in detector["surfaces"]}
    bore, tracker = surfaces["solenoid-bore"], surfaces["strip-envelope"]
    project = camera()

    with plt.rc_context({"font.family": "DejaVu Sans", "text.color": INK, "axes.labelcolor": INK}):
        fig = plt.figure(figsize=(11.7, 6.25), facecolor="white")
        fig.text(0.055, 0.938, "Simulated dimuon event", fontsize=21, weight="bold")
        fig.text(
            0.055,
            0.890,
            rf"PYTHIA8 + DELPHES   |   $\sqrt{{s}} = 13$ TeV   |   ROOT entry {ENTRY}",
            color=MUTED,
            fontsize=10,
        )
        fig.text(0.952, 0.937, rf"$m_{{\mu\mu}} = {mass:.2f}$ GeV", ha="right", fontsize=18)
        fig.text(
            0.952,
            0.891,
            rf"Ideal axial field  $B_z = +{field:g}$ T",
            color=MUTED,
            ha="right",
            fontsize=10,
        )
        fig.add_artist(
            Line2D(
                [0.055, 0.952], [0.865, 0.865], transform=fig.transFigure, lw=0.7, color="#b5b8ba"
            )
        )

        scene = fig.add_axes([0.050, 0.315, 0.565, 0.495])
        scene.set(xlim=(-7.5, 7.5), ylim=(-4.25, 4.25), aspect="equal")
        scene.axis("off")
        scene.set_title(
            "(a) Detector envelopes and tracks",
            loc="left",
            fontsize=11,
            fontweight="bold",
            pad=12,
        )
        draw_cylinder(scene, project, bore, BORE)
        draw_cylinder(scene, project, tracker, TRACKER)
        beam = project @ np.array([[0, 0], [0, 0], [-bore["half_length_m"], bore["half_length_m"]]])
        scene.plot(*beam, ls="--", color=MUTED, alpha=0.45, lw=0.85)
        scene.annotate(
            "",
            xy=beam[:, -1],
            xytext=beam[:, -1] - 0.7 * project[:, 2],
            arrowprops={"arrowstyle": "->", "color": MUTED, "lw": 1},
        )
        scene.text(*(beam[:, -1] + [0.14, 0.12]), r"$+z$", fontsize=9, color=MUTED)
        scene.plot([-7, -6], [-3.8, -3.8], color=INK, lw=1.1)
        scene.text(-6.5, -3.99, "1 m", fontsize=8, ha="center", va="top")

        xy = fig.add_axes([0.692, 0.520, 0.184, 0.271])
        rz = fig.add_axes([0.645, 0.265, 0.285, 0.174])
        setup_projection(
            xy,
            "(b) Transverse plane",
            ((-3.22, 3.22), (-3.22, 3.22)),
            ([-3, 0, 3], [-3, 0, 3]),
            ("x (m)", "y (m)"),
        )
        setup_projection(
            rz,
            "(c) Longitudinal plane",
            ((-6.55, 6.55), (0, 3.22)),
            ([-6, -3, 0, 3, 6], [0, 1, 2, 3]),
            ("z (m)", "r (m)"),
        )
        for surface, gray in ((bore, BORE), (tracker, TRACKER)):
            radius, half = surface["radius_m"], surface["half_length_m"]
            xy.add_patch(Circle((0, 0), radius, fill=False, color=gray, lw=0.9))
            rz.add_patch(Rectangle((-half, 0), 2 * half, radius, fill=False, color=gray, lw=0.9))

        rows = []
        for muon in muons:
            charge = muon["charge"]
            color = COLORS[charge]
            vector = FourVector.from_pt_eta_phi_mass(
                *(muon[key] for key in ("pt", "eta", "phi", "mass"))
            )
            track = trajectory(TrackState((0.0, 0.0, 0.0), vector, charge), bz=field)
            points = np.asarray(track["points"])
            exit_path = track["field_exit_path_m"]
            if exit_path is not None:
                points = points[np.asarray(track["path_m"]) <= exit_path]
            draw_track(scene, project @ points.T, color, exit_path is not None)
            draw_track(xy, points[:, :2].T, color, exit_path is not None)
            x, y, z = points.T
            draw_track(rz, np.array([z, np.hypot(x, y)]), color, exit_path is not None)
            radius = muon["pt"] / (CURVATURE_GEV_T_METRES * abs(charge * field))
            rows.append(
                [
                    r"$\mu^-$" if charge < 0 else r"$\mu^+$",
                    f"{muon['pt']:.2f}",
                    f"{muon['eta']:+.3f}",
                    f"{muon['phi']:+.3f}",
                    f"{radius:.2f}",
                ]
            )

        for ax in (scene, xy, rz):
            ax.scatter([0], [0], s=16, color=INK, zorder=6, clip_on=False)
        scene.legend(
            handles=[
                Line2D([], [], color=BORE, lw=1.15, label="Solenoid bore"),
                Line2D([], [], color=TRACKER, lw=1.15, label="Tracker envelope"),
                Line2D(
                    [], [], color=INK, marker="o", ls="", markersize=3.5, label="Assumed vertex"
                ),
                Line2D(
                    [],
                    [],
                    color=MUTED,
                    marker="o",
                    ls="",
                    mfc="white",
                    markersize=4.5,
                    label="Field boundary",
                ),
            ],
            loc="lower center",
            bbox_to_anchor=(0.5, -0.135),
            frameon=False,
            fontsize=8.5,
            ncol=4,
            handlelength=1.1,
            columnspacing=1.25,
        )
        table_ax = fig.add_axes([0.056, 0.088, 0.898, 0.137])
        table_ax.axis("off")
        table = table_ax.table(
            cellText=rows,
            colLabels=[
                r"Particle",
                r"$p_T$ (GeV/c)",
                r"$\eta$",
                r"$\phi$ (rad)",
                r"Curvature radius $R$ (m)",
            ],
            cellLoc="center",
            bbox=[0, 0, 1, 1],
        )
        table.auto_set_font_size(False)
        table.set_fontsize(9.7)
        for (row, col), cell in table.get_celld().items():
            cell.set_facecolor("white")
            cell.set_edgecolor("#c8cbcd")
            cell.set_linewidth(0.6)
            cell.visible_edges = "TB" if row == 0 else "B"
            if row == 0:
                cell.set_text_props(weight="bold")
            elif col == 0:
                cell.get_text().set_color(COLORS[muons[row - 1]["charge"]])
        fig.text(
            0.055,
            0.041,
            "Paths are extrapolated from reconstructed momenta. "
            "Boundary intersections are model predictions.",
            fontsize=8.8,
            color=MUTED,
        )
        fig.savefig(ROOT / "docs/assets/paper-simulated-dimuon.png", dpi=230)
        plt.close(fig)
    print(f"Rendered DELPHES fixture entry {ENTRY}: {mass:.6f} GeV")


if __name__ == "__main__":
    main()
