#!/usr/bin/env bash
# Build the save, run every offline test, and only then install it (with --install).
set -euo pipefail
cd "$(dirname "$0")/.."
install=""
args=()
for a in "$@"; do if [ "$a" = "--install" ]; then install=1; else args+=("$a"); fi; done
node tools/gen-tts.mjs ${args[@]+"${args[@]}"}
for t in market panel stock harvest; do lua tools/test-$t.lua; done
if [ -n "$install" ]; then node tools/gen-tts.mjs ${args[@]+"${args[@]}"} --install | tail -1; fi
