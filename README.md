# HEPLab

HEPLab is an educational charged-particle transport and dimuon-analysis
workbench. It implements a numerical reference in Python, a Rust backend, and
a reproducible analysis of public CMS event data.

## Offline dimuon quickstart

Use `uv` 0.12.1 and Python 3.12 from the repository root. The initial sync
downloads missing dependencies. The analysis uses a committed synthetic sample.

```bash
uv sync --locked --python 3.12 --extra analysis
uv run --offline --no-sync heplab run dimuon --simulation --input examples/dimuon/synthetic-events.json --output artifacts/quickstart-dimuon.json
uv run --offline --no-sync heplab reproduce artifacts/quickstart-dimuon.json
uv run --offline --no-sync heplab plot artifacts/quickstart-dimuon.json
```

Expect three events, one selected pair near **91.2 GeV**, a JSON cutflow and
histogram with provenance, and a PNG plot. The replay checks the result digest.
Use a fresh output path when you rerun the analysis.

## Results and limits

| Result | Measured outcome | Scope |
| --- | --- | --- |
| RK4 transport | Convergence order **3.99985** over six step sizes. Maximum matched-path RK4–DOP853 endpoint discrepancy **3.29 × 10⁻¹² m** over 18 OAE cases. | Exact uniform-field orbit for the convergence test and the same pinned CMS field function for both integrators. |
| Frozen CMS reference regression | **Υ(2S) fails** with a −49.30 MeV residual against a 30 MeV tolerance. | Event-disjoint split within one source file. |
| Separate-file CMS study | 200,000 entries with zero shared selected event IDs. The joint fit’s Υ(3S) residual was **−30.36 MeV** against a 30 MeV diagnostic tolerance. | Same Run2016G campaign. Exploratory fits and statistical uncertainties. |
| Composite trajectory timing | **0.283 ms** Rust/PyO3 and **1.178 ms** Python median on a fixed Windows CPU fixture. | One operation, 50 warm-ups and 500 timed calls per route. |

![Log-log RK4 convergence plot against an exact uniform-field orbit](docs/assets/rk4-convergence.png)

The workbench implements the helix and field transport, candidate selection,
histograms, provenance, and fit models. CMS supplies the recorded data and
field parameterization. PYTHIA8 and DELPHES supply the separate fast-simulation
chain, and SciPy and iminuit supply numerical solvers. Experimental detector
calibration and cross-section inference remain open.

[Illustrated project paper (PDF)](docs/assets/HEPLab-Project-Documentation.pdf) · [Mermaid architecture diagrams](docs/engineering/paper-architecture.md) · [Methods, evidence files, and CV wording](docs/engineering/portfolio-evidence.md) · [Frozen CMS regression](docs/engineering/cms-physics-regression-v2.md)

## Apps

- **Desktop Workbench** (Qt): simulate, inspect events in 3D with replay, compare runs. [Build guide](docs/engineering/windows-workbench-package.md).
- **Mobile** (Flutter): offline tracker, absorber and lessons on the Rust kernel. [Build guide](mobile/README.md).
- **Web** (ASP.NET Core): public guide, live Z analysis and the Field Lab at `/field-lab/`. [Web guide](web/README.md).

## How it fits together

```mermaid
flowchart LR
    ROOT["NanoAOD or DELPHES ROOT"] --> Reader["Uproot and Awkward readers"]
    Reader --> Events["Schema-v1 events"]
    Fixture["Offline JSON fixture"] --> Events
    Events --> Cuts["Muon cuts and pair ranking"]
    Cuts --> Result["Cutflow, mass histogram, provenance"]
    Result --> CLI["CLI and notebooks"]
    Physics["Python or Rust trajectory backend"] --> Desktop["Qt Workbench and local worker"]
```

- [Engineering handbook and contracts](docs/engineering/README.md)
- [Notebook execution and masterclass replay](notebooks/README.md)
- [Windows Workbench build and smoke test](docs/engineering/windows-workbench-package.md)
- [Independent public guide and ASP.NET Core site](web/README.md)
- [Fast-simulation runtime](docs/engineering/sim-runtime.md)
- [CERN Open Data record 30522](https://opendata.cern.ch/record/30522)

The documentation job runs the notebook, numerical, and strict handbook checks.
Run the Python suite from the repository root.

```bash
uv sync --locked --python 3.12 --extra analysis --extra serve --extra dev
uv run --offline --no-sync python -m pytest
```

See [CONTRIBUTING](CONTRIBUTING.md), [SECURITY](SECURITY.md) and the [changelog](CHANGELOG.md).

## License

Apache-2.0 for HEPLab. CERN Open Data inputs retain their per-record terms.
See [LICENSE](LICENSE) and the [dataset manifest](manifests/datasets/run2016g_doublemuon.yaml).
