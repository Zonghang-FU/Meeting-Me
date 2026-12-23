#!/bin/bash
set -euo pipefail
app=${1:?Expected an app bundle}
entitlements="$(dirname "$0")/../Resources/MeetingMe.entitlements"
sign_identity="${SIGN_IDENTITY:-}"
if [[ -z "$sign_identity" ]]; then
  identities=$(security find-identity -v -p codesigning 2>/dev/null || true)
  for pattern in "Developer ID Application:" "Meeting Me Dev" "Apple Development:"; do
    match=$(printf '%s\n' "$identities" | grep -m1 "$pattern" | sed -E 's/.*"([^"]+)".*/\1/' || true)
    if [[ -n "$match" ]]; then
      sign_identity="$match"
      break
    fi
  done
  sign_identity="${sign_identity:--}"
fi

timestamp=--timestamp=none
if [[ "$sign_identity" == "Developer ID Application:"* ]]; then
  timestamp=--timestamp
fi
codesign --force --sign "$sign_identity" "$timestamp" --options runtime --entitlements "$entitlements" "$app"
codesign --verify --strict "$app"
# A missing audio-input entitlement prevents even the microphone prompt.
codesign -d --entitlements - --xml "$app" 2>/dev/null |
  python3 -c 'import plistlib, sys
sys.exit(plistlib.loads(sys.stdin.buffer.read()).get("com.apple.security.device.audio-input") is not True)'
