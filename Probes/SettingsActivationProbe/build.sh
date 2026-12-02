#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
OUTPUT="$ROOT/.build/probes/SettingsActivationProbe"
mkdir -p "$(dirname "$OUTPUT")"
swiftc "$ROOT/Probes/SettingsActivationProbe/main.swift" -o "$OUTPUT"
echo "Built $OUTPUT (not launched)"
