#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

if ! command -v cargo >/dev/null 2>&1; then
  echo "cargo not found. Install Rust (https://rustup.rs) to build WebRTC AEC3." >&2
  exit 1
fi

manifest="Native/aec3/Cargo.toml"
target_dir="Vendor/AEC3/target"
out_dir="Vendor/AEC3"
xcfw="$out_dir/MeetingMeAEC3.xcframework"

mkdir -p "$out_dir"
export RUSTFLAGS="${RUSTFLAGS:-} --remap-path-prefix=$PWD=/src --remap-path-prefix=$HOME=/build"
MACOSX_DEPLOYMENT_TARGET=14.0 cargo build --release --manifest-path "$manifest" --target-dir "$target_dir"

lib="$target_dir/release/libmeetingme_aec3.a"
if [[ ! -f "$lib" ]]; then
  echo "Expected static library not found at $lib" >&2
  exit 1
fi

rm -rf "$xcfw"
xcodebuild -create-xcframework \
  -library "$lib" \
  -headers "Native/aec3/include" \
  -output "$xcfw"

echo "Built $xcfw"
