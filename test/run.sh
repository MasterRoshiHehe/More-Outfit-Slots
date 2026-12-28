#!/bin/sh
# Runs the offline tests: needs luau and luau-analyze (github.com/luau-lang/luau releases) on PATH or in $LUAU_BIN.
set -e
cd "$(dirname "$0")"
B=${LUAU_BIN:-}
mkdir -p build
{ cat ../scripts/outfit_slots.luau; echo; echo "return OutfitSlots"; } > build/outfit_slots_mod.luau
${B}luau outfit_slots.test.luau
