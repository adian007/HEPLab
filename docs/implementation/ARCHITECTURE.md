# Scientific execution

Python remains the independent reference. The optional serve extra provides the strict v1 models in `heplab.schema.scientific`. The checked schema in `contracts/scientific-v1.schema.json` contains eleven definitions. Existing event readers remain separate. The v1 simulation configuration currently covers the transverse muon experiment.

The Qt Workspace menu, Razor /field-lab/ and Flutter share the analytical solver in kernels/physics-core/src/field_lab.rs. The portable crate exports a static library, a shared library and WebAssembly. Call heplab_field_v1 then copy exactly the returned byte count from heplab_result_v1 on the same thread before the next calculation. The JSON protocol also exposes field_lab for CLI and PyO3. No remote service is required after loading the engine. The existing workbench remains local.

The v1 configuration digest hashes the ASCII model identifier followed by big-endian binary64 momentum and field, signed 32-bit charge, binary64 path and unsigned 32-bit interval count. The UI uses 512 intervals. The model assumes uniform axial field in vacuum, initial momentum along +x and stable muons.

## Live Z lab

tools/build_z_events.py serializes 4000 practice_events with seed 7 as truth flags and arrays of pT, eta, phi, mass, charge and isolation. The browser loads the fixture and WebAssembly only when the panel is opened. z-analysis.mjs selects one maximum scalar pT sum pair per event. Rust calculates the invariant mass and scans the peak model. Python checks the outputs in tools/verify_live_z.py.

## Linked analysis, 16 December 2026

The live Z analyzer retains one chosen pair per selected event. z-inspector.mjs uses the same records as z-export.mjs. The heplab-live-z-v1 JSON envelope contains config, RunProvenance and result. CSV has a # JSON metadata line followed by 100 bins and both flow rows. Source event numbers start at one and muon indices at zero. Studio maps raw intervals to distinct nonnegative event keys and routes requests through jobs.event.

## Mobile tracker, 17 December 2026

heplab_tracker_v1 takes pT, Bz, signed unit charge, 3D path length, pseudorapidity and absolute PDG ID. It reuses the analytic Rust propagator and existing result buffer. Flutter projects 513 world points orthographically. The ideal-barrel-v1 config digest includes eta and species. Legacy uniform-muon-v1 replay remains available.

## Silicon tracker, 17 December 2026

heplab_silicon_v1 returns silicon-barrel-v1 via the existing thread-local buffer. Rust intersects successive finite cylinders and applies the existing thin-slab and electronics kernels per sensor. Time-uniform resampling supports playback with changing speed. Each trial uses the chosen seed and layer index. The threshold scan reuses analog samples.

## Mobile absorber and Learn, 17 December 2026

heplab_silicon_v2 uses bit 0 for scattering and bit 1 for Moyal sampling. The v1 entry point keeps the original mean-loss path. heplab_cascade_v1 returns seeded segments and a configuration digest. Learn creates an independent SQLite lessons table keyed by stable lesson IDs. Points derive from unique completions.

## Learn course map, 17 December 2026

CourseTrail draws a path behind accessible tappable rows. Learn advances from lecture to two quiz stages and a completion summary. Lecture extensions use existing lesson IDs as keys.

## Interactive lectures and detector visuals

Illustration uses Scene and BeamScene for native Rust simulation output and a separate schematic painter for the five introductory atomic and decay topics. Calendar days are stored as UTC day numbers constructed from local year, month and day. SQLite transactions record a completion and study date together. Achievements are derived from unique lessons and study days.
