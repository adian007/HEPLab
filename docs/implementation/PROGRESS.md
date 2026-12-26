# Implementation status

Completed and tested event-aware normalized errors, clustered closure reports, positive mean-preserving lognormal toy response metadata, v1 contract types, training-only Υ diagnostics and the first shared analytical muon experiment. Qt and Razor run the new engine. Flutter has a CustomPainter, SQLite storage, replay, comparison and clipboard JSON exchange. Only host tests have verified the Flutter calculation and slider.

The four-platform release remains open. Remaining work includes device checks, broader transport and materials, particle catalog, live Z selection and fitting, further modularization, reconstruction, the other experiments and the services in MASTER_PLAN. No new detector calibration or device performance claim.

## Android milestone, 15 December 2026

Built the dual-ABI debug APK at mobile/build/app/outputs/flutter-apk/app-debug.apk. Both libraries and Flutter runtimes passed mobile/verify_apk.py. On the isolated API 37 x86-64 emulator, airplane mode launch displayed 1.6678 m and 13.417 ns. Switching from muon to antimuon reflected the track. Android reported 8054 ms cold startup for this debug launch, exceeding the target. The native 24-case comparison passed. Physical devices, iOS and release performance remain open.

## 16 December 2026

SQLite recovery and replay passed on the x86-64 Lab emulator. The release-mode APK uses local debug signing. Both packaged architectures passed verification. Activity display met the timing threshold in three release runs, but the System UI stalled. Usable startup on reference hardware is still open.

The education page now includes a separate live Z analysis using Rust WebAssembly. Four cut sets passed numerical comparison, including the fitted peak and empty selection. Guided checkpoints still use the fixed teaching example. The simulation is synthetic and the fit has no experimental calibration.

## Linked analysis, 16 December 2026

Live Z JSON replay, CSV and linked event inspection are implemented. Studio now links plots and bin rows to the event picker. Moving the Core button connection after viewport creation addresses a null Qt receiver.

## Mobile tracker, 17 December 2026

Mobile now supports rotating and zooming the tracker, XY and XZ projections, playback, scrubbing, jumping to crossings and pinning tracks. Choose either charge for electrons, muons, charged pions and protons. Presets cover curling tracks, forward particles and field-free motion.

## Silicon tracker, 17 December 2026

The Android lab has silicon and vacuum modes, three experiment presets, layer digits, repeatable scattering trials and a nine-setting threshold scan. Earlier vacuum runs remain readable.

## Mobile absorber and Learn, 17 December 2026

The redesigned phone app separates Tracker, Showers and Learn. The silicon tracker compares sampled to mean deposits. The absorber supports three beam choices and rotatable geometry. Learn has ten lessons across three units with progress, XP and lab links.

## Learn course map, 17 December 2026

Learn includes 10 map stops across three units, 10 worked examples and 20 multiple-choice questions. The installed Samsung build displayed lesson nodes and unit counts.

## Interactive lectures and detector visuals

Relativistic motion and detector physics join the original chapters. All 16 lecture stops now have an interactive illustration, explanatory guide, worked example and three questions. Tracker and absorber share lighting effects. The absorber shows partial counts at the current depth and full-event totals below.
