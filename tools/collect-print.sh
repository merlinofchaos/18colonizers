#!/usr/bin/env bash
# Gather every ready-to-print file into one flat folder: the PDFs, the STLs, and the sticker sheet
# (PNG and the Print & Cut SVG). Test prints go to a separate tests folder beside it. The inventories (print/inventory/*.csv) go one
# level up, beside the folder.
#   tools/collect-print.sh [folder]     default: the Google Drive folder Gaming/18Colonizers/print
# The folder is emptied of PDFs, STLs, PNGs and SVGs first, so nothing stale is left behind.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT="${1:-$HOME/Google Drive/Gaming/18Colonizers/print}"
mkdir -p "$OUT"
find "$OUT" -maxdepth 1 -type f \( -name '*.pdf' -o -name '*.stl' -o -name '*.png' -o -name '*.svg' \) -delete
cp print/cards/*.pdf print/boards/*.pdf "$OUT/"
cp print/3d/pieces/*.stl print/3d/hexes/*.stl print/3d/sea-frame/*.stl print/3d/storage/*.stl "$OUT/"
cp print/stickers/stickers.png print/stickers/stickers_print_and_cut.svg "$OUT/"
INV="$(dirname "$OUT")"
# test prints (print/tests) go to their own folder beside it, never into the print folder
mkdir -p "$INV/tests"
cp print/tests/* "$INV/tests/" 2>/dev/null || true
rm -f "$INV/print-inventory.csv"
for f in print/inventory/*.csv; do cp "$f" "$INV/print-inventory-$(basename "$f")"; done
echo "collected into $OUT:"
ls -1 "$OUT"
