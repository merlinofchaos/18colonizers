#!/usr/bin/env bash
# Gather every ready-to-print file into one flat folder: the PDFs, the STLs, and the sticker sheet
# (PNG and the Print & Cut SVG). The hex test STLs go in with a TEST- prefix.
#   tools/collect-print.sh [folder]     default: the Google Drive folder Gaming/18Colonizers/print
# The folder is emptied of PDFs, STLs, PNGs and SVGs first, so nothing stale is left behind.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT="${1:-$HOME/Google Drive/Gaming/18Colonizers/print}"
mkdir -p "$OUT"
find "$OUT" -maxdepth 1 -type f \( -name '*.pdf' -o -name '*.stl' -o -name '*.png' -o -name '*.svg' \) -delete
cp print/cards/*.pdf print/boards/*.pdf "$OUT/"
cp print/3d/pieces/*.stl "$OUT/"
for f in print/3d/hex-test/*.stl; do cp "$f" "$OUT/TEST-$(basename "$f")"; done
cp print/stickers/stickers.png print/stickers/stickers_print_and_cut.svg "$OUT/"
echo "collected into $OUT:"
ls -1 "$OUT"
