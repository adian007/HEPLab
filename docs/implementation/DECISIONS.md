# Implementation decisions

- Treat independent events as sampling units. With in-range event vector v and total N, Qt accumulates the norm of (v_i − p_i sum(v))/N across events. Raw errors use v_i and cumulative errors use its prefix sum. Undefined normalized values are blank in CSV. Signed fractions require a positive finite total.
- Dimuon artifacts retain candidate sumw2 and add event_clusters_v1 only for multi-candidate events. Closure reconstructs event outer products, verifies the event diagonal and applies the normalization Jacobian. Refuse missing clustered ledgers. Limit dense reports to 2048 bins to bound memory.
- Keep the frozen CMS gates unchanged. Study development rows only and count each pair once across the three duplicated labels.
- Build WebAssembly from Cargo during .NET builds. Use the existing uniform-field solver for all clients. Keep synchronous UI calls bounded. Mobile and browser replay recompute from controls rather than trusting imported measurements.

- Keep live Z results independent from the fixed guided artifact. The conditional multinomial fit uses 20 one-GeV bins in [81,101), a fixed 2.5 GeV Gaussian sampled at bin centers and a flat component. Scan means from 86 to 96 by 0.1 GeV and signal fractions in steps of 0.02. Suppress results below 100 entries, below 10 log likelihood improvement over flat or at a mean boundary. These are teaching heuristics without significance or interval coverage claims.

## Linked analysis, 16 December 2026

Replay requires HTTPS or localhost for Web Crypto. The SHA-256 digest covers compact JSON in the field order defined by runAnalysis, including sample and WebAssembly byte digests. Import accepts reordered keys, rejects changed fields and recomputes measurements. Digests identify inputs and provide no proof of authorship. Fractions exclude flows and use binomial marginal errors for one unit-weight pair per independent event. Cumulative Studio links describe the selected interval only.

## Mobile tracker, 17 December 2026

Show first layer intersections analytically instead of inferring them from the display mesh. With radial displacement r, transverse radius R and u = r/(2R), the path is r cosh(η) asin(u)/u with the continuous straight-line limit. Exclude u > 1, |z| > 2 m and crossings beyond the requested path. This ideal geometry has no material or sensor simulation.

## Silicon tracker, 17 December 2026

Use PDG silicon density, excitation energy and Sternheimer coefficients with mean Bethe loss. Collapse each slab to a surface and apply the incidence-corrected path length. Treat loss as local deposit. Use first outward crossings only. Electrons retain vacuum transport. Reject unsupported grazing incidence and thin-step violations. The 10-bit electronics settings are illustrative.

## Mobile absorber and Learn, 17 December 2026

Treat the thick absorber as a separate experiment. The binary Heitler model conserves a scalar energy budget, with schematic angles. The constant interaction length samples the first inelastic proton vertex only. No simulated hadronic final states. The mean-centred Moyal model approximates the thin-loss core and omits hard transfer tails.

## Learn course map, 17 December 2026

Keep all stops available for direct review. Highlight the first incomplete lesson. Preserve existing completions and award 10 XP once per lesson after both questions are correct.

## Interactive lectures and detector visuals

Preserve previous lesson IDs and XP. Award 10 XP once per lesson and advance one level per 40 XP. A completed review counts toward the daily streak. Never infer dates for older records. The streak can continue through today if yesterday was the last study day. Atomic illustrations are schematic. The absorber playback axis is depth, not particle time.
