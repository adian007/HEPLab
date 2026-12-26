# HEPLab Mobile

Flutter 3.50.3 and Dart 3.14.3 were used for development. Install the Rust toolchain pinned at the repository root and run these commands there. Generated native libraries are ignored by Git and must be rebuilt whenever the kernel changes.

## Android

Set ANDROID_NDK_HOME to Android NDK r28c and ANDROID_HOME to the SDK. Use Java 17 or newer.

```sh
rustup target add aarch64-linux-android x86_64-linux-android
python mobile/build_native.py android
cd mobile
flutter pub get
flutter build apk --debug --target-platform android-arm64,android-x64
```

## iOS device on macOS

Install Xcode and the Flutter iOS toolchain. The device archive is linked via Flutter/Debug.xcconfig and Release.xcconfig. Simulator slices and distribution signing are separate work.

```sh
rustup target add aarch64-apple-ios
python3 mobile/build_native.py ios
cd mobile
flutter pub get
flutter build ios --release --no-codesign
```

## Host tests

Build kernels/portable with cargo build --release --locked --manifest-path kernels/portable/Cargo.toml from the root. From mobile run flutter test --dart-define=HEPLAB_LIBRARY=<absolute native DLL, dylib or so path>.

For device acceptance, disable connectivity before launch. Sweep Bz through zero and reverse the charge. Save a run, close the process and replay it from history. Check the clipboard interchange with the browser field lab. A device run is required for performance and SQLite acceptance.

## Ideal barrel experiment

Drag to rotate, zoom with + and −, or select XY or XZ. Playback compresses or stretches each flight to six seconds. The timeline shows elapsed physical nanoseconds. White markers indicate the first outward contact with each cylinder, including tangencies. Open Barrel crossings to seek to a contact. Pin a track, switch species at the same charge and momentum and compare flight times. For example a proton and a positron follow the same spatial curve but the proton takes longer.

Tracks start at the origin along positive x with pz = pT sinh(η). The uniform axial field bends the transverse momentum. The four radii are 0.25, 0.50, 0.75 and 1 m with half-length 2 m. These are teaching dimensions. No endcaps, stochastic response, energy loss, decay, scattering or radiation are modeled. Display interpolation uses 512 equal path intervals. Crossings are calculated independently in Rust. Masses follow the [PDG particle listings](https://pdg.lbl.gov/2025/listings/contents_listings.html).

## Silicon mode

Choose Experiments for ionization loss, multiple scattering or a threshold study. Expand Barrel crossings to see individual deposits and signals. Under Silicon readout, adjust thickness and threshold, repeat a trial or select a row in the threshold scan. Each scan varies only the discriminator. The four channels use 1 ADC count per keV, zero pedestal, 4 counts RMS Gaussian noise and 10-bit saturation. This is a teaching model without experimental calibration.

The [PDG silicon table](https://pdg.lbl.gov/2024/AtomicNuclearProperties/MUE/muE_silicon_Si.txt) supplies density, excitation energy and density-effect parameters. See also [PDG material data](https://pdg.lbl.gov/2024/AtomicNuclearProperties/HTML/silicon_Si.html). The engine uses mean Bethe collision loss and the Gaussian Highland core for singly charged muons, pions and protons and their antiparticles. Each 100–1000 µm shell is treated as a thin surface on first outward contact. It requires βγ between 0.2 and 100, incidence cosine at least 0.12 and at most 10% kinetic energy loss per crossing. It omits straggling, recoils, nuclear reactions, repeat visits and secondary transport. Electrons and positrons use vacuum mode.

## Fluctuations, showers and learning

Tracker uses the previous mean model when fluctuations are off. When enabled, add ξ times (−2 log |Z| − γ − log 2) to the mean Bethe loss, with standard normal Z, Euler constant γ and the PDG Landau scale ξ. The mean-centred Moyal shape is an educational approximation. It does not reproduce the hard-transfer tail. Existing thin-step guards still apply.

Showers is a separate silicon absorber. Electron and photon primaries use a binary Heitler model with 9.37 cm steps, equal splitting, a 40.19 MeV cutoff and illustrative opening angles. Energy below cutoff deposits after a full step. Particles escaping earlier contribute to leakage. This produces discrete changes with depth. For protons, 100 tracks independently sample first interaction depths from an exponential with mean 46.52 cm. Transport ends at that vertex. No hadronic final states or showers are inferred. Material constants follow the [PDG silicon table](https://pdg.lbl.gov/2024/AtomicNuclearProperties/HTML/silicon_Si.html).

Learn offers ten offline lessons about atomic structure, nuclear physics and running experiments. Each unique completed lesson earns ten points on this device. Review and retry are available without penalties. Tracker history and course progress are separate. Absorber runs are not stored in tracker history.

## Interactive course update

Learn now has five chapters and 16 lectures. Drag illustrations to rotate, press play or scrub to explore a transition, time or depth. The introductory illustrations are schematic and do not calculate quantum states. Track and absorber scenes use the native Rust model. Answer all three questions to complete a lesson. Every four unique lessons advance a level. Completed reviews extend local calendar streaks without extra XP. Expand Achievements for your eight milestones. Older progress is preserved without inferring activity dates.

In Showers, the moving plane clips the display at a selected depth. The counter follows visible vertices while the results below describe the full block. Tracker lighting and staves are display aids and do not change the modeled material budget.
