# Changelog

Notable changes are listed here. No version has been released yet.

## Unreleased

### Added
- Desktop Workbench redesign: flat theme, navigation rail, header with command
  palette, live bend preview, event replay and rounded plot ticks.
- Schematic 3D detector generated in code, with a camera-following cutaway and
  cells that light up where a path passes.
- New HEPLab mark across desktop, web, Android and iOS.
- Mobile app restyled with a neutral palette and a shaded 3D tracker.
- Flutter mobile app with tracker, absorber and lessons.
- Field Lab and live Z analysis on the web, sharing the Rust kernel.
- CI for the mobile app, the portable kernel and the web analysis scripts.

### Changed
- Ruff now also covers `tools`, `desktop` and `mobile`.
- Android release builds use a private key when `key.properties` exists.

### Known limits
- The frozen Υ(2S) regression fails its 30 MeV tolerance.
- No detector calibration or cross-section inference.
