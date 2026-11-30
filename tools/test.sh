#!/usr/bin/env bash
# Build the save and run every offline test.
set -euo pipefail
cd "$(dirname "$0")/.."
node tools/gen-tts.mjs "$@"
for t in market panel stock; do lua tools/test-$t.lua; done
