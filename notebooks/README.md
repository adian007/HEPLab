# Notebooks

## Training gallery

The gallery uses the public `heplab` API only. Synthetic notebooks are clearly
labelled; CMS and PYTHIA/DELPHES examples are capability-gated by checked-in
fixtures or runtime discovery.

| Notebook | Workflow | Data scope | Required extras |
|---|---|---|---|
| `gallery/01_environment_verification.ipynb` | Install, version and API verification | Synthetic/no data | core |
| `gallery/02_first_event_inspection.ipynb` | First schema event and invariant mass | Synthetic Z sample | core |
| `gallery/03_dimuon_spectrum.ipynb` | Cutflow, histogram and public API replay | Synthetic Z sample | `analysis` |
| `gallery/04_fit_and_reproducible_report.ipynb` | Fit, provenance and offline export | Synthetic Z artifact | `analysis` |
| `masterclass/z-boson.ipynb` | Guided Z-boson laboratory | Synthetic Z sample | `notebook`, `analysis` |

CI executes the four entries in `gallery/gallery.json` in fresh kernels and
requires the synthetic fit to converge. It also executes the guided masterclass
with a generated synthetic Workbench artifact and verifies its replay.

```bash
uv sync --locked --python 3.12 --extra analysis --extra notebook
uv run --offline --no-sync python tools/check_training_gallery.py --execute
uv run --offline --no-sync python tools/check_z_boson_notebook.py notebooks/masterclass/z-boson.ipynb
```

To reproduce a Workbench run, use **Export for Jupyter**, put
`heplab-z-boson-result.json` next to the notebook, and run all cells in a fresh
HEPLab kernel. See the [learning platform design](../docs/engineering/learning-platform.md)
for the full handoff.

```mermaid
flowchart LR
    N[Notebook request] --> P[Public Python services]
    P --> E[Validated analysis or simulation]
    E --> A[Immutable artifact and units]
    A --> V[Interactive explanation and plots]
```

The [engineering interface plan](../docs/engineering/12-interfaces.md) tracks the
separate proposals for measured Z, simulation closure, and diphoton notebooks.
