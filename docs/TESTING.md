# Tests

> **In force since 2026-12-12 (Pat's rules of 2026-12-04 and 2026-12-09, verbatim in [USER_DIRECTIVES](USER_DIRECTIVES.md)):** one check stays. Audit it before you run it, and run it only before a deliverable. No save tests unless Pat asks. GitHub Actions are not used unless Pat asks. Do not write new tests unless Pat asks.

## The one kept check

`scripts/toolchain/test-resume-state.gd`, with its helper `game/tests/resume_metrics_main.gd`.

- Launch: it boots the real main scene (`res://scenes/main.tscn`) and starts the first mission.
- Same-build back out and resume: it sends the resume and focus notifications that Android sends when a player comes back to the app, waits, and fails unless the game is still paused in the same mission, its simulation state is unchanged, and a resume report arrived. It reads and writes no save file.

Run it from the repository root (Linux; the script path must be absolute because it sits outside the Godot project):

```sh
scripts/toolchain/headless.sh --editor --import --quit
scripts/toolchain/headless.sh --script "$PWD/scripts/toolchain/test-resume-state.gd"
```

It prints one `RESUME_TEST ... result=true` line and exits 0 on a pass, 1 on a failure. Also check the output for `SCRIPT ERROR` and `ERROR:` lines. On Windows, from a PowerShell prompt at the repository root: `scripts\toolchain\win\headless.ps1 -Action Raw -Isolate -GodotArgs '--script',"$PWD\scripts\toolchain\test-resume-state.gd"`.

It runs headless, so it shows the layout-only phase, not a drawn frame. It is not physical-device evidence.

## Archived tests

Every other test, the suite registry (`suites.txt`), the runners (`test.sh`, `test-suite.ps1`, `full-sweep.ps1`), suite selection and the test-only workflow `gauntlet-pr-checks.yml` are in `_scrap-20261212/`, at their original paths. `_scrap-20261212/WHY.md` gives one reason per file. Earlier retirements are in `_scrap-20261111/` (reasons in `.fable/TEST_TRIM.md`). An Android package is not part of testing; a debug package is built on request through `android-validation.yml` (see [WORKFLOW](WORKFLOW.md) and [PLAYTEST_ANDROID](PLAYTEST_ANDROID.md)).

## Environment

[Carried on 2026-11-12 from the retired CODEX_ENVIRONMENT and DESKTOP_HANDOFF
documents, now under `_scrap-20261111/docs/`.]

Godot 4.6.3 stable, GDScript, Compatibility renderer. `game/` is the project
root. The Linux wrappers need Bash and GNU utilities, Python 3, curl, unzip and
JDK 17. The Android SDK and emulator are not needed for import and the kept check. Use
existing tools before installing or changing versions.

Linux, from the repository root:

```sh
export PATH="$HOME/.cache/sirens-song-toolchain/bin:$PATH"
scripts/toolchain/install-godot.sh
scripts/toolchain/headless.sh --editor --import --quit
scripts/toolchain/headless.sh --script "$PWD/scripts/toolchain/test-resume-state.gd"
```

The last command is the one kept check. The installer verifies
pinned official downloads and does not put its binary on PATH. Overrides:
`JAVA_HOME`, `TOOLCHAIN_CACHE`, `GAME_DIR`, `GODOT_BIN`, `ARTIFACT_DIR` and the
capture variables. The default cache is `/workspace/.sirens-song-toolchain`
only if that directory already exists, otherwise
`${XDG_CACHE_HOME:-$HOME/.cache}/sirens-song-toolchain`; artifacts default to
its `artifacts/` folder. 

Godot user data (saves, profiles, settings) is normally
`%APPDATA%/Godot/app_userdata/Siren's Song` on Windows and
`~/.local/share/godot/app_userdata/Siren's Song` on Linux; respect any explicit
XDG or Godot user-data override, and back up existing data before replacing
it. Do not overwrite desktop or phone progress with test fixtures.

Signing: the development keystore is tracked at
`scripts/toolchain/signing/sirens-song-debug.keystore`; its public certificate
SHA256 is `32bcb2287acd01c1f58c26997c7639f3072c74c6b03ab2a24656dc7cd1c7dc3c`.
Never generate a replacement on a cache miss. No release or store key is in
the repository.

Evidence from the cloud period (route-map screenshots, test logs, parity
scripts) is preserved on the branch `archive/cloud-desktop-20261023`. Raw
reports and captures stay outside the active tree.
