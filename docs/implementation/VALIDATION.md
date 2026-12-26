# Verification record

Windows baseline had 442 Python passes and two skips, 18 Rust tests and 1,141 parity cases each for the CLI and installed extension. After implementation the Python suite with native kernels required passed 459 tests. USD and ipywidgets remained skipped. Rust passed 20 tests. Fresh CLI and PyO3 builds each passed 1,141 parity cases. Ruff, mypy and handbook checks passed.

The Windows native ABI and Node WebAssembly matched Python for 24 configurations each at 129 samples per trajectory, relative tolerance 2e-11 and absolute tolerance 2e-10. Qt Release compiled and the scientific plot CTest passed including the magnetic dialog. The Razor Release runtime check passed 20 pages and 19 assets. Playwright rendered the initial trajectory. NuGet vulnerability data was unavailable. Flutter analysis and two Windows host tests passed against the native DLL. Device performance, offline operation, storage and iOS builds remain unverified.

## CMS study

Run `python -m tools.upsilon_training_v1` to reproduce [the training report](upsilon-training-v1.json). Of 2048 training pairs, 1369 entered the fit. The shared Gaussian width was 72.55 MeV for both |η| below 1.2 and 136.49 MeV otherwise. The inclusive 2S residual was −10.82 ± 11.75 MeV statistical. A flat background shifted it to −12.36 MeV and requiring both transverse momenta at least 4 GeV/c gave −7.99 MeV. These correlated variations do not isolate a momentum scale bias. The trigger OR is fixed and matching information is absent. Systematic uncertainty and independent new data are outstanding.

The [frozen 2S regression](../engineering/cms-physics-regression-v2.md) remains failed at −49.30 MeV and the [separate-file 3S diagnostic](../engineering/portfolio-evidence.md) remains outside tolerance at −30.36 MeV. Both thresholds remain 30 MeV.

## Android verification, 15 December 2026

Both NDK r28c libraries exported heplab_field_v1 and heplab_result_v1. An isolated API 37 x86-64 emulator executed mobile/test/android_probe.c against the staged .so. All 24 configurations passed Python checks on 129 points, time, provenance and momentum drift. Native Windows and WebAssembly passed the same run. ARM64 execution remains unverified. Flutter analysis was clean and three host tests passed, including pointwise charge reversal. Four separate Python tests passed for APK verification, including missing and mismatched libraries.
The dual-ABI debug APK passed packaging checks. Offline launch and charge reversal succeeded on the x86-64 emulator. SQLite replay could not be confirmed after the emulator stalled on restart. The observed 8054 ms launch was one debug sample.

## Android replay and launch measurements, 16 December 2026

After the previous process and emulator stopped, the Lab AVD retained run 1. SQLite integrity_check returned ok. ExperimentPackage validated the stored payload, including configuration digest and 513 points. In airplane mode, selecting that history row restored the antimuon at 1 GeV/c, 2 T and 4 m. The muon comparison remained visible, with radius 1.6678 m and flight time 13.417 ns.

Cold process launches via am start -W used API 37, x86-64, SwiftShader, two emulator cores, 3072 MB and airplane mode. OS caches remained warm. An initial debug series during compilation took 8698, 6589 and 4870 ms. A separate debug series after reboot timed out twice and returned 11192 ms once. Release mode then returned 2375, 1963 and 1578 ms (median 1963). One release memory snapshot recorded PSS 64453 KB and RSS 190824 KB. System UI, phone and launcher ANRs appeared in logcat. A System UI dialog obscured the rendered app. Build order, system load and warm caches confound comparison. These first-display measurements do not certify interactive readiness, FPS or slider latency.

## Live synthetic Z analysis

21 Rust tests passed. Native and WASM code share the FourVector implementation. Python independently checked selected masses, pair multiplicity, truth counts, flows, all bins and the fit scan. Default selection yielded 2114 events and a 91.2 GeV peak. Relaxed selection yielded 3165 events, 3991 pairs and 91.2 GeV. Tighter cuts yielded 1165 events and 91.3 GeV. Empty selection returned no fit. Playwright confirmed default and empty results. Production runtime verified 20 pages and 21 assets. NuGet vulnerability data remained unavailable.

## Linked analysis, 16 December 2026

Release site checks covered 20 pages and 23 assets. Playwright downloaded both formats, selected event 21 in the 90–91 GeV/c² bin and restored 2,114 selected events after clearing cuts. Python and Node with Rust WASM agreed on 2,114, 3,165, 1,165 and zero selections. Checks include pair identity, flow membership, normalized errors, reordered configuration, changed inputs and recomputation after result edits. NuGet vulnerability metadata was unavailable (NU1900).
The rebuilt Release Qt application passed four targeted Windows Qt 6.8.3 tests covering synchronized selection, plot and picker reset, event errors and magnetic recomputation. The initial offscreen synchronization test failed without diagnostics. Native Windows rerun passed without warnings. The worker was disabled.

## Mobile tracker, 17 December 2026

22 Rust library tests passed including radial and longitudinal coordinates, missed layers and mass-dependent flight. Four Flutter tests passed on Windows with the release Rust DLL, including tracker replay and a 390 × 860 widget test of playback, projection and zero field. Flutter analysis was clean. These are numerical and host UI checks. No calibrated detector response or device performance is implied.
Final release-mode APK passed arm64-v8a and x86_64 ELF and FFI symbol checks. SHA-256 DC7661956BDC5939F5188CC2F2A68638CAB88433048073F6E8264CF268E67772

## Silicon tracker, 17 December 2026

24 core tests and five Flutter host tests passed. Flutter analysis was clean. The silicon collision stopping-power test uses the 1 GeV kinetic-energy muon row, 1.803 MeV cm²/g with absolute tolerance 0.01. Tests cover energy balance, deterministic replay, varying kicks, independent threshold reruns and malformed seeds. The earlier APK launched on Samsung SM-S906B in 1546 ms with no INTERNET permission. Radio settings were unchanged.
Final APK SHA-256 0344836D76C077A50F94CF9B84BDD0AD8B53AE806A44CA8DC5D5636EF8B49E7D. Both Android ABIs passed ELF and symbol checks. Samsung SM-S906B in-place install succeeded. One cold activity launch took 1517 ms. The package lacks INTERNET permission. The visible silicon trial showed 490.5 keV lost and 4/4 signals above threshold. No system network changes or airplane-mode tests.

## Mobile absorber and Learn, 17 December 2026

27 Rust library tests and 8 Flutter tests passed. Flutter analysis was clean. Checks cover seeded loss, energy budget, 5000 simulated proton paths against exponential attenuation, retries, lesson navigation and narrow screens. Release APK passed both ABI checks. Samsung SM-S906B launch measured 1369 ms once. Observed 586.8 keV tracker loss, 42 model conversions for 4 GeV, and the course start screen. No internet permission. Quiz progress was tested with an in-memory store, not by altering the phone user’s records.

## Learn course map, 17 December 2026

10 Flutter tests passed, including course coverage, narrow dark map with prior completion, wrong answer, retry and progression. Flutter analysis clean. Both Android ABIs verified. In-place Samsung install and Learn map confirmed. User quiz records were not modified by tests.

## Interactive lectures and detector visuals

12 Flutter tests passed, including all 16 lecture scenes, quiz progression, calendar streak gaps and leap day, narrow layout, native replay and shower modes. The course tests use in-memory progress. Long-term physical SQLite streak persistence and device FPS remain unverified.
Final Flutter analyzer clean. Release APK 7A716A597ACD59FDB3BB4218A1405BAFCB44FCE0D26EE6E26363835066CBD364 passed both native ABI and symbol checks. Samsung SM-S906B launch took 1672 ms in one cold sample. The Learn screen showed 16 lessons, level, streak and eight achievements.
