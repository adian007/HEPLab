# HEPLab numerical and dimuon evidence

## Charged-particle transport

For motion transverse to a uniform magnetic field, equate the Lorentz force
to the rate of change of momentum to obtain $R=p_T/(0.299792458\,|q/e|\,|B|)$.
Here $p_T$ is in GeV/c, $B$ in tesla, and $R$ in metres. A circle segment has
sagitta $R-\sqrt{R^2-(L/2)^2}$ for chord length $L$. Charge reverses the signed
displacement and zero field gives a straight line.

The same RK4 step used by the production Python tracker was tested on an exact
uniform-field orbit over a 1 m path without momentum renormalization. Six steps
from 125 to 3.90625 mm give an endpoint-error slope of **3.99985**. On 18
trajectories using the pinned CMS OAE field, the largest matched-path RK4–DOP853
discrepancy was **3.29 × 10⁻¹² m** and the largest relative momentum drift before
renormalization was **6.66 × 10⁻¹⁶**. The separate boundary case terminated at
1.15334 m, and the parameters of the uniform comparison used the same path.
These are numerical tests in a fixed field model.

![Log-log plot of RK4 endpoint error against step length](../assets/rk4-convergence.png)

```bash
uv run --offline --no-sync python tools/verify_curvature.py --plot artifacts/rk4-convergence.png
```

[Machine-readable convergence results](../assets/rk4-convergence.json)

## CMS separate-file Υ comparison

The selected pair is the opposite-charge pair with the largest scalar $p_T$
sum. The invariant mass is $m_{\mu\mu}^2=(p_1+p_2)^2$ in natural units.
For this diagnostic, the selection and fit inputs were declared in
`manifests/reference/upsilon-holdout-v1.json` before reading the reserved range.
The new file belongs to the same Run2016G campaign. It is separate from the
first development file, with zero selected event IDs shared with the frozen
v2 fixture. The overlap check covers the selected event IDs in those fixtures.

| Stage | Events |
| --- | ---: |
| Entries read in the reserved slice | 200,000 |
| Certified | 200,000 |
| Certified and fired a declared Υ trigger | 2,717 |
| Opposite-charge candidate after muon cuts | 2,618 |
| Candidate in the 8.85–10.85 GeV joint fit window | 1,809 |

The joint fit uses three Gaussian peaks with individually free means and a
common width, plus an exponential background. The simple baseline fits one
Gaussian and an exponential to binned counts in each original window. The
legacy unbinned column reruns the v2 single-window likelihood on this file.

| State | Original unbinned mean (GeV) | Binned baseline mean (GeV) | Joint mean ± fit error (GeV) | Joint residual (MeV) |
| --- | ---: | ---: | ---: | ---: |
| Υ(1S) | 9.44312 | 9.44155 | 9.44479 ± 0.00514 | −15.51 |
| Υ(2S) | 10.03763 | 10.02140 | 10.01359 ± 0.00992 | −9.67 |
| Υ(3S) | 10.34000 | 10.34000, bound hit | 10.32484 ± 0.01167 | −30.36 |

The joint Υ(3S) point estimate exceeds the declared 30 MeV diagnostic
tolerance by 0.36 MeV. Its fit error is about 11.67 MeV. Both single-window
Υ(3S) means sit at the lower mean bound, so their point estimates have limited
interpretability. In 100 seeded Poisson injections from the fitted model family,
all fits passed the numerical diagnostics, with observed nominal 95% interval
coverage of 95%, 92%, and 93%. The injection biases were +0.30, +1.17, and −0.80
MeV. These trials do not address line-shape mismatch or any experimental
systematics. The original v2 Υ(2S) gate remains failed at **−49.30 MeV** against
its **30 MeV** tolerance.

```bash
uv run --no-sync python -m tools.verify_upsilon_holdout --output artifacts/upsilon-separate-file-v1.json
```

The command checks the declared size and Adler-32 and reads a bounded HTTPS
entry slice. Supply `--input` to reproduce from a local full ROOT file.
The recorded run used NumPy 2.5.4, SciPy 1.18.1, Uproot 5.7.7 and iminuit 2.33.0.

[Separate-file report](../assets/upsilon-separate-file-v1.json) · [Frozen v2 regression](cms-physics-regression-v2.md) · [CMS Open Data record 30522](https://opendata.cern.ch/record/30522) · [CMS simultaneous Υ fit example](https://cms-results.web.cern.ch/cms-results/public-results/publications/BPH-24-004/)

## Backend timing

All four fixtures agreed within the comparison tolerance before timing. A single
composite trajectory call covers sampling, field exit, and surface crossings
with one PyO3 round trip. On the measured Windows x64 host, 50 warm-ups and 500
timed calls produced the following results.

| Composite trajectory timing | Median (ms) | p95 (ms) |
| --- | ---: | ---: |
| Python reference entry point | 1.178 | 1.719 |
| Rust composite entry point via PyO3 | 0.283 | 0.497 |
| PyO3 with pre-encoded request, including Rust JSON work | 0.083 | 0.133 |
| Python JSON encoding and decoding only | 0.177 | 0.340 |

The binding was built from this repository with Rust 1.99.1 and maturin 1.16.0.
The Windows `heplab-kernels` 0.1.0 wheel had SHA-256
`9a1b86002cef62842a9e29a305c46c5c52b157e2762e230abf9ccc6aa61944b7`.
The timings are sequential samples from a fixed CPU fixture and cannot be
added as an exact decomposition or extrapolated to end-to-end throughput.

```bash
uv run --offline --no-sync python tools/benchmark_backends.py --warmup 50 --repeats 500
```

[Backend report and fixture digests](../assets/backend-microbenchmark.json) · [Native engine build](native-engine.md)

## CV and interview notes

Use only the verbs that reflect your own contribution. Credit CMS for the open
data and OAE model, SciPy for DOP853, iminuit for optimization, and the external
packages for event generation and fast detector simulation.

- Verified a charged-particle RK4 trajectory solver against an exact orbit at six step sizes. Measured convergence order 3.99985 and checked 18 pinned-field trajectories against DOP853.
- Replayed a predeclared CMS dimuon selection on a separate 200,000-entry file slice. Audited zero overlapping selected event IDs and reported a joint Υ(3S) residual of −30.36 MeV against a 30 MeV diagnostic tolerance.
- Benchmarked a composite Rust/PyO3 trajectory call on a fixed Windows CPU fixture. Measured 0.283 ms median and 0.497 ms p95 versus 1.178 ms and 1.719 ms for Python, after establishing numeric parity.

On a whiteboard, derive the radius formula and explain why halving the step
should reduce the fourth-order error by about 16. Then show how ranking by
scalar $p_T$ before the mass cut avoids preferring candidates near the answer.
Explain separately what it would take to infer a detector calibration.
