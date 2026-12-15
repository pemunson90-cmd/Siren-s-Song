#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "$0")/common.sh"
require_project
target="${1:-android}"
case "$target" in
    android) preset=Android; output="$ARTIFACT_DIR/sirens-song-debug.apk"; mode=--export-debug ;;
    # Dec 10 review item 6 (Pat, 14 Dec 2026 10:16 PM ET, "All four"): a release-mode package runs the faster engine
    # and carries no developer console, dev shortcuts or SS_ diagnostics. It is signed with Pat's release key when
    # GODOT_ANDROID_KEYSTORE_RELEASE_PATH/_USER/_PASSWORD are set, otherwise with the tracked development key, so it
    # installs over the debug builds on the phone. Not the default build.
    android-release) preset=Android; output="$ARTIFACT_DIR/sirens-song-release.apk"; mode=--export-release ;;
    linux) preset=Linux; output="$ARTIFACT_DIR/sirens-song.x86_64"; mode=--export-debug ;;
    *) echo "Usage: $0 [android|android-release|linux]" >&2; exit 2 ;;
esac
dev_signed=true
if [[ "$target" == android-release ]]; then
    if [[ -n "${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:-}" ]]; then
        dev_signed=false
    else
        export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$(dirname -- "$0")/signing/sirens-song-debug.keystore"
        export GODOT_ANDROID_KEYSTORE_RELEASE_USER=androiddebugkey GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=android
        GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$(readlink -f "$GODOT_ANDROID_KEYSTORE_RELEASE_PATH")"
        echo "Release-mode package signed with the development key (no release key given)"
    fi
fi
"$(dirname -- "$0")/configure.sh"
"$GODOT_BIN" --headless --path "$GAME_DIR" --editor --import
# Pat, 11 Dec 2026 9:12 PM ET ("Yes to all"): each build carries its own version, so the phone can tell builds apart.
# The version comes from the commit count; the tracked export_presets.cfg is restored after the export.
if [[ "$target" == android* ]]; then
    build_number="$(git -C "$GAME_DIR" rev-list --count HEAD 2>/dev/null || echo 1)"
    presets="$GAME_DIR/export_presets.cfg"
    cp "$presets" "$presets.build-backup"
    trap 'mv -f "$presets.build-backup" "$presets"' EXIT
    sed -i -E "s/^version\/code=.*/version\/code=$build_number/; s/^version\/name=.*/version\/name=\"0.1.$build_number\"/" "$presets"
    echo "Android version 0.1.$build_number (code $build_number)"
fi
"$GODOT_BIN" --headless --path "$GAME_DIR" "$mode" "$preset" "$output"
test -s "$output"
if [[ "$target" == android* ]] && "$dev_signed"; then
    apksigner="$(find "$ANDROID_HOME/build-tools" -mindepth 2 -maxdepth 2 -name apksigner | sort -V | tail -1)"
    test -n "$apksigner"
    "$apksigner" verify --verbose --print-certs "$output" | tee "$ARTIFACT_DIR/apk-signature.txt"
    pinned="$(tr -d '[:space:]' < "$(dirname -- "$0")/signing/sirens-song-debug.certificate.sha256")"
    mapfile -t signers < <(grep -E 'certificate SHA-256 digest:' "$ARTIFACT_DIR/apk-signature.txt" | awk '{print tolower($NF)}')
    test "${#signers[@]}" -gt 0 || { echo "APK signer check failed: no certificate SHA-256 line" >&2; exit 1; }
    for signer in "${signers[@]}"; do
        [[ "$signer" == "$pinned" ]] || { echo "APK signer check failed: expected $pinned, got $signer" >&2; exit 1; }
    done
    echo "APK signer SHA-256 matches pinned development certificate: $pinned"
fi
(cd -- "$(dirname -- "$output")" && sha256sum "$(basename -- "$output")") | tee "$output.sha256"
