# Resume from D:\HEPLab

Preserve the existing user edits to README, mkdocs.yml, project TeX/PDF and paper architecture files. Changes are uncommitted. Review MASTER_PLAN, VALIDATION and git status.

Use .cache/desktop-build-venv/Scripts/python.exe with pytest tests -o addopts= -q -rs. Run cargo test --offline --locked --manifest-path kernels/physics-core/Cargo.toml. Build kernels/portable/Cargo.toml in release mode for the host and wasm32-unknown-unknown. Run tools/verify_field_lab.py with --native kernels/portable/target/release/heplab_portable.dll and --wasm kernels/portable/target/wasm32-unknown-unknown/release/heplab_portable.wasm. Run tools/verify_rust_engine.py against the debug CLI and .cache/field-test/heplab_kernels.pyd.

Use cmake --build build/desktop-ci-verified --config Release --parallel 1. Parallel MSBuild stalled on this host. Run ctest --test-dir build/desktop-ci-verified -C Release -R scientific_plot --output-on-failure. Build web/HEPLab.Web in Release with .NET 10. The page is /field-lab/.

Flutter 3.50.3 is in .cache/flutter-sdk. Set ANDROID_NDK_HOME to .cache/android-ndk-r28c and ANDROID_HOME to the user Android SDK. Run python mobile/build_native.py android then flutter build apk --debug --target-platform android-arm64,android-x64 from mobile. Test offline on a device before claiming parity. On macOS install Xcode, Flutter and aarch64-apple-ios via rustup, run python3 mobile/build_native.py ios then flutter pub get and flutter build ios --release --no-codesign from mobile. Check exported symbols and run on a signed device. No simulator library is staged.

Next verify real devices, SQLite replay and field reversal. Extend the existing guided Z lab with live selection from practice_events(4000, seed=7). Keep reported fits distinct from the guided precomputed example.

## Android verification

Run mobile/verify_apk.py on the dual-ABI debug APK with --nm pointing at the NDK llvm-nm executable. To repeat numerical verification, compile mobile/test/android_probe.c with the NDK x86_64-linux-android24-clang driver linking -lheplab_portable from android/app/src/main/jniLibs/x86_64. Push both files to an isolated device test directory. Run the probe there with LD_LIBRARY_PATH=. and capture its stdout as UTF-8 JSON lines. Pass the file via --android-results to tools/verify_field_lab.py together with --native and --wasm. This run used .cache/android-field.jsonl. A fresh emulator profile was created in .cache/avds on D: because C: lacked space.

The Android debug build succeeded and the packaged ABIs passed verification. API 37 x86-64 offline rendering and charge reversal were observed. First debug launch took 8054 ms. Review the restart delay before performance work. The test AVD lives under .cache/avds/Lab.avd. Do not use the original profile for tests.
After saving the antimuon run, the emulator stalled during restart. Even independent shell commands stopped responding. The temporary instance was stopped. SQLite persistence and replay across restarts remain unverified. Retry on a fresh emulator or physical device and capture logcat before stopping the app.

## Current handoff, 16 December 2026

This supersedes the earlier pending replay and live Z items. Both passed. The Lab emulator was shut down normally. Use mobile/measure_startup.py --adb <adb path> --serial emulator-5584 on the dedicated offline emulator. It force-stops only HEPLab between samples. The release APK in mobile/build/app/outputs/flutter-apk is locally debug-signed. Do not distribute as a production release.

Next run cold starts on physical ARM64 with first-frame and input timing. Test on macOS for iOS. For web, open /education/ and expand Live analysis. Run python tools/verify_live_z.py kernels/portable/target/wasm32-unknown-unknown/release/heplab_portable.wasm after building the portable crate for wasm32. The existing CI includes the parity check. Add provenance-bearing export and linked event inspection next. Remaining advanced transport, catalog, applications and services are tracked in MASTER_PLAN.

## Linked analysis, 16 December 2026

The live Z export and inspection task above is complete. On /education/ expand Live analysis over localhost or HTTPS. Select a bin, inspect the chosen muons, export CSV or JSON and reload JSON to recompute. Rerun tools/verify_live_z.py as above. Next exercise Studio Bin values → Inspect event with a running worker and a multi-event job, including switching runs. Physical Android input timing, iOS builds and the remaining MASTER_PLAN items are open.
Use the Windows Qt platform for synchronized view tests. The final Release build and four targeted Windows tests passed. Offscreen synchronization remains unresolved.

## Mobile tracker, 17 December 2026

Rebuild mobile/build_native.py android before Flutter packaging. The tracker requires heplab_tracker_v1. Next run the updated APK offline on Android and check rotation, layer seeking, SQLite replay and time to first interaction. Profile dense helices before pursuing GPU acceleration. The new iOS linker flag needs a macOS build. The Studio worker integration test remains open.
The locally debug-signed release-mode APK is in mobile/build/app/outputs/flutter-apk/app-release.apk. Both packaged ABIs passed static checks. Device testing of this build remains open.

## Silicon deployment, 17 December 2026

The release-mode APK in mobile/build/app/outputs/flutter-apk/app-release.apk was installed in place and launched on the attached Samsung SM-S906B. Local debug signing remains in use. Silicon readout was observed with no INTERNET permission. 24 Rust tests and five Flutter tests passed. Rebuild mobile/build_native.py android for heplab_silicon_v1. Next verify physical-device SQLite replay for the new sensor settings, profile rendering and extend first-pass transport with straggling and repeated crossings. iOS remains unverified.

## Mobile absorber and Learn, 17 December 2026

Release-mode APK installed in place on the Samsung SM-S906B. Verify persistence of course completions in an isolated emulator next. The new heplab_silicon_v2 and heplab_cascade_v1 exports require rebuilding native libraries. iOS, device frame rates, calibrated spectra and hadronic products remain open. Separate absorber and tracker models are described in mobile/README.md.

## Learn course map, 17 December 2026

The updated release-mode APK was installed and the Learn map opened on the Samsung. Progress tests use a memory store. Verify persistence across process restart on an isolated test device. Lesson data is split between mobile/lib/learn.dart and mobile/lib/lectures.dart. Navigation and XP are keyed by stable IDs.

## Interactive lectures and detector visuals

Installed the updated release-mode APK in place on Samsung SM-S906B and confirmed the new Learn map after launch. The 12 Flutter tests and analyzer passed. See mobile/lib/illustration.dart, optics.dart, tracker.dart and absorber.dart. No user quiz answers were submitted. Next test streak persistence across restarts on a test device, profile frame timing with the new renderers, and review readability with enlarged text. iOS remains unverified.
