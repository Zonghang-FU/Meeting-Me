#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mode=${CONFIGURATION:-release}
if [[ ! -f Vendor/AEC3/MeetingMeAEC3.xcframework/Info.plist ]] && command -v cargo >/dev/null 2>&1; then
  scripts/build-aec3.sh
fi
swift build -c "$mode" -j 6 --product MeetingMe
bin=$(swift build -c "$mode" --show-bin-path)
target="$PWD/dist/Meeting Me.app"
mkdir -p "$PWD/dist"
stage=$(mktemp -d "$PWD/dist/.stage.XXXXXX")
trap 'rm -rf "$stage"' EXIT
app="$stage/Meeting Me.app"
mkdir -p "$app/Contents/"{MacOS,Resources}
cp Resources/{mlx_worker.py,download_qwen.py,qwen-models.json,cohere-transcribe-*.json,Launch.icns} scripts/install-mlx.sh "$app/Contents/Resources/"
cp -R Resources/silero-vad-unified-v6.0.0.mlmodelc Resources/Silero-VAD-LICENSE.txt "$app/Contents/Resources/"
cp -R Sources/MeetingMe/Languages "$app/Contents/Resources/"
cp LICENSE "$app/Contents/Resources/Meeting-Me-LICENSE.txt"
cp Resources/Info.plist "$app/Contents/"
cp "$bin/MeetingMe" "$app/Contents/MacOS/"
swift scripts/icon.swift "$stage/AppIcon.iconset"
iconutil -c icns "$stage/AppIcon.iconset" -o "$app/Contents/Resources/AppIcon.icns"
if [[ -f Vendor/AEC3/MeetingMeAEC3.xcframework/Info.plist ]]; then
  cp Resources/Sonora-LICENSE.txt "$app/Contents/Resources/"
fi
if [[ -d Vendor/FluidAudio ]]; then
  cp -R Vendor/FluidAudio/{LICENSE,ThirdPartyLicenses} "$app/Contents/Resources/"
fi
scripts/sign-app.sh "$app"
if [[ -d "$target" ]]; then
  # Atomic exchange avoids modifying a signed executable in place.
  python3 - "$app" "$target" <<'PY'
import ctypes, os, sys
lib = ctypes.CDLL(None, use_errno=True)
if lib.renamex_np(os.fsencode(sys.argv[1]), os.fsencode(sys.argv[2]), 2):
    err = ctypes.get_errno()
    raise OSError(err, os.strerror(err))
PY
else
  mv "$app" "$target"
fi
echo "$target"
