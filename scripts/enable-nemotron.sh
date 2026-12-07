#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
rev=503b4bd1bbf7220882de39fe8ae6716aae4132da
repo=${1:-"$PWD/.build/fluid-source"}
if [[ ! -d "$repo/.git" ]]; then
  git init -q "$repo"
  git -C "$repo" fetch --depth=1 https://github.com/FluidInference/FluidAudio.git "$rev"
fi
mkdir -p Vendor/FluidAudio
git -C "$repo" archive "$rev" Sources/{FluidAudio,FastClusterWrapper,MachTaskSelfWrapper} LICENSE ThirdPartyLicenses | tar -x -C Vendor/FluidAudio
touch Package.swift
