# Implementation checklist

- [x] Inspect checkout, preserve existing documentation changes and run baseline commands.
- [x] Correct event-correlated normalized uncertainties in Qt and Python and test exports.
- [x] Align educational response terminology and metadata.
- [x] Investigate Υ residuals without tuning on held-out data.
- [x] Add versioned scientific types, schemas and compatibility tests.
- [ ] Separate calculation and presentation in the workbench, viewport, server and exports.
- [ ] Extend Rust transport, diagnostics, cancellation, stochastic sampling, material models and catalog.
- [x] Verify native Windows and WebAssembly trajectory parity and both Android library exports.
- [ ] Run one Rust magnetic laboratory in Studio, Web, Android and iOS. Check numerical parity, latency, memory and offline operation per platform.
- [x] Verify Android emulator SQLite persistence and offline replay after restart.
- [x] Compare Android debug and release activity startup and record limitations.
- [x] Implement live synthetic Z selection, mass reconstruction, truth efficiency, histogram and teaching fit alongside guided mode.
- [x] Export live Z JSON and CSV with provenance, replay cuts and inspect linked pairs.
- [x] Link Studio histogram intervals to event choices.
- [ ] Verify Studio worker retrieval end to end and finish Studio tools, mobile experiments and cross-device replay.
- [ ] Extend simulation tiers, reconstruction, scientific visualization, fits, systematics and independent CMS validation.
- [ ] Extend Learn and Data. Implement Cloud and API behind a separate authenticated boundary.
- [ ] Build private Classroom and Research workflows, AR fallback and grounded AI assistance.
- [ ] Cover all requested experiments with equations, interactive controls, numerical tests and documented domains.

Only check completed scope. Partial work and verification belong in PROGRESS and VALIDATION.


## Mobile tracker, 17 December 2026

- [x] Add offline 3D helical tracks, particle and antiparticle selection, time-of-flight comparison and first barrel crossings.
- [ ] Profile the tracker on Android hardware and validate material and readout models independently.

## Silicon tracker, 17 December 2026

- [x] Integrate first-pass silicon loss, scattering, electronics, seeded replay and threshold scan in the mobile tracker.
- [ ] Extend transport to repeat crossings, energy-loss fluctuations and independent detector-response benchmarks.

## Mobile absorber and Learn, 17 December 2026

- [x] Add seeded Moyal fluctuations, an educational electromagnetic cascade and first nuclear interaction depths.
- [x] Ship mobile Learn with local progress, 10 lessons, quizzes, retries and lab navigation.
- [ ] Benchmark spectra, add hadronic final states via validated transport and test course persistence across restarts.

## Learn course map, 17 December 2026

- [x] Introduce a winding mobile course map with lectures, examples, two-question quizzes and review.

## Interactive lectures and detector visuals

- [x] Extend Learn to five chapters, 16 interactive lecture scenes, 48 questions, five levels, daily streaks and eight achievements.
- [x] Add segmented tracker rendering, depth playback and interaction counts to the absorber.
