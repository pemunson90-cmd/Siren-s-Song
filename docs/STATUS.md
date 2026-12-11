# Status

Updated: 2026-12-11.

## Current main baseline

- The normal branch model uses claude/integration. Main is protected; the remediation and Fold candidate remain on review branches.

- The [Android remediation candidate](https://github.com/pemunson90-cmd/Siren-s-Song/pull/270) has not been integrated into main.
- Current remote main: 86bba8d7518cf49adf6f1901c6e4f6a5b8a78e0d (ping UI and onboarding, water motion, silent-running balance options). The remediation update retains that gameplay.
- Target: Samsung Galaxy Z Fold 7, arm64-v8a, up to 120 Hz; cover 2520 x 1080, inner 2184 x 1968. Select 120 FPS in Settings; 60 FPS remains the default.
- Android is arm64-only; Android-Emulator is x86_64-only. Native smoke on main is opt-in at manual dispatch. Regional ambience uses looped Ogg Vorbis; raw PCM machinery/effects remain WAV.
- The former Fable overhaul records and two scrap folders are in the [pre-remediation archive](https://github.com/pemunson90-cmd/Siren-s-Song/tree/archive/pre-remediation-20261211). Historical audits are not current release evidence.

## Fold 7 inner-screen candidate

The review branch is based on the Android remediation candidate 9ee10519. The Fold's inner display uses a full-width chart, fixed fleet and action controls, an anchored tools drawer, and a single header. Tactical detail remains available under Tools > More > Details. The six Shelf operations now have 2400 × 2160 to 2880 × 2560 charts, longer air and drone budgets, and unchanged legacy-save geometry. The HUD changes do not modify the dive rules and are not yet physical-device acceptance or a release.

## Next action

Install the signed debug build on the Fold 7. Check that the 120 FPS choice survives an app restart and that the game fits both displays. The setting is a frame cap, not a measured device frame rate.
