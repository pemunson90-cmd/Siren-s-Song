# Windows toolchain (PowerShell 5.1)

Native Windows counterparts of the Linux Bash scripts in `scripts/toolchain`. They
need no WSL. Run them from any folder; they find the repository from their own
location. Where the examples say `powershell -File`, you can also run the script
directly from a PowerShell prompt.

If PowerShell refuses to run scripts, start them with
`powershell -NoProfile -ExecutionPolicy Bypass -File <script> ...`.

## Where things live

- Cache: `%USERPROFILE%\.cache\sirens-song-toolchain` (override with `TOOLCHAIN_CACHE`)
- Godot editor: `<cache>\win\Godot_v4.6.3-stable_win64_console.exe` (override with `GODOT_BIN`)
- Downloaded zip: `<cache>\downloads`
- Logs: `<cache>\artifacts\<name>.log` (override with `ARTIFACT_DIR`)
- Isolated user data for tests: `<cache>\isolated-userdata`

## 1. install-godot.ps1

```
powershell -File scripts\toolchain\win\install-godot.ps1
```

Downloads the official Godot 4.6.3 Windows zip only if it is not already in the
downloads folder, checks its SHA512 against the pinned value, and refuses (exit 1)
if it does not match. It extracts only when the exes are missing, then prints the
console exe path and `--version`. Running it again is safe and changes nothing.

## 2. headless.ps1

```
headless.ps1 -Action Import -Isolate
headless.ps1 -Action Raw -Isolate -GodotArgs '--script',"$PWD\scripts\toolchain\test-resume-state.gd"
headless.ps1 -Action Raw -GodotArgs --version
```

- `Import` imports the project. `Raw` passes your arguments straight to Godot.
  `Script` runs one script from `res://tests/` that ends with a
  `CHECKS N FAILURES M` summary line (`-Prefix` sets its label).
- The second example runs the one kept check (launch, then back out and resume in
  the same build); see [docs/TESTING.md](../../../docs/TESTING.md). It passes when
  Godot exits 0 and prints `RESUME_TEST ... result=true`.
- `-Windowed` opens a real window instead of `--headless`.
- `-Isolate` points `APPDATA` and `LOCALAPPDATA` at a private folder for the Godot
  process only, so runs never touch your real saves in
  `%APPDATA%\Godot\app_userdata`. Use `-UserDataRoot <folder>` to choose the folder.
- Output is filtered to summary lines, FAIL lines and errors; add `-ShowAll` for
  everything. The full output is always in the log file.
- Exit code is non-zero on a non-zero Godot exit, script errors, `ERROR:` lines,
  "resources still in use" or leak lines, a missing summary line in `Script`
  mode, or a timeout (`-TimeoutSec`, default 480).

## Archived

`test-suite.ps1`, `full-sweep.ps1`, `sweep-skip.txt`, the `Core` action of
`headless.ps1` and `scripts\toolchain\check-suites.py` were archived on
2026-12-12 with every suite they ran (Pat's rulings of 2026-12-04 and
2026-12-09). They are in `_scrap-20261212/`, with one reason per file in
`_scrap-20261212/WHY.md`.

## build-apk.ps1

Builds the debug Android APK with no GitHub Actions and no installer, PATH or system changes.

```
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\toolchain\win\build-apk.ps1 [-Repo <repository folder>] [-OutDir <folder>] [-InstallOnly]
```

Installs only what is missing, into `<cache>\android` (zips from `<cache>\downloads`, each checked against its published checksum): Godot 4.6.3 Android export templates (SHA512, from github.com/godotengine/godot), Eclipse Temurin JDK 17 (SHA256, Adoptium), and the Android command-line tools (SHA256, dl.google.com), then through `sdkmanager` only `platform-tools`, `build-tools;36.0.0` (as CI uses) and `platforms;android-36`. The script answers the SDK licence prompts for those packages only. No NDK, Gradle or Android Studio is needed (the preset uses the prebuilt template, `use_gradle_build=false`).

Godot runs with a private `APPDATA` (`<cache>\android\godot-appdata`) holding the templates and editor settings (JDK, SDK and the tracked `scripts\toolchain\signing\sirens-song-debug.keystore`), so your own Godot settings are untouched. It then imports and runs `--export-debug Android`, and fails unless the APK's signing certificate SHA-256 equals `signing\sirens-song-debug.certificate.sha256`. The keystore is never regenerated.

Output: `<cache>\apk-local\sirens-song-debug.apk` (plus `.sha256`, `apk-signature.txt`, `build-apk.log`). Version code and name come from `game\export_presets.cfg`.
