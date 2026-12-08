# Offline ROOT reader fixtures

Each fixture projects 12 entries into a small ROOT TTree with original branch
names and values. The oracle records SHA-256 checksums, event IDs, weights,
muon fields, and an expected dimuon cutflow and mass list. It uses a separate
scalar mass formula directly on the native leaves.

| File | Input and scope | Selected pairs |
| --- | --- | ---: |
| nanoaod_sample.root | CERN record 30522, entries 0–11 of the first file. Projection from the local 100k-row excerpt, SHA-256 03581363d6f0d9ba4f6f74e784ad96906531ccd07f0fdf45bc3ad1bbb0c50a1c. | 2 |
| delphes_sample.root | PYTHIA8 8.312 → DELPHES 3.5.1 CMS card, 13 TeV dimuons, seed 42, entries 0–11. Source ROOT SHA-256 60855e4290c420f9ffad051b5563596923e7827d0373c765947acb3268069b80. | 3 |

The DELPHES projection uses Uproot-written dotted branches. Its coverage is the
physical leaves, and the original ROOT container is outside this fixture’s
coverage. Negative weight handling has a separate synthetic regression.

Run the regression with uv run --offline --no-sync python -m pytest
tests/test_native_reader_goldens.py. Regenerate the projections with
python tools/build_reader_goldens.py <nanoaod.root> <delphes.root>.
ROOT container bytes may differ when regenerated. The oracle records each
published fixture hash, and comparisons of physical values use tolerances.

[CMS Open Data record 30522, CC0](https://opendata.cern.ch/record/30522)
