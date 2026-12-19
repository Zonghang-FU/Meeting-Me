#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
rev=7c22cc6131a618302283e6c13f92e7d66e432ddc
repo=${1:-"$PWD/.build/fluid-source"}
if ! git -C "$repo" cat-file -e "$rev^{commit}" 2>/dev/null; then
  git init -q "$repo"
  git -C "$repo" fetch --depth=1 https://github.com/FluidInference/FluidAudio.git "$rev"
fi
# Rotate the previous snapshot so removed Swift files cannot shadow the pinned release.
mkdir -p Vendor
stage=$(mktemp -d "Vendor/.fluid.XXXXXX")
git -C "$repo" archive "$rev" Sources/{FluidAudio,FastClusterWrapper,MachTaskSelfWrapper} LICENSE ThirdPartyLicenses | tar -x -C "$stage"
if [[ -d Vendor/FluidAudio ]]; then
  mkdir -p .build
  mv Vendor/FluidAudio "$(mktemp -d .build/fluid-backup.XXXXXX)/FluidAudio"
fi
mv "$stage" Vendor/FluidAudio
touch Package.swift
