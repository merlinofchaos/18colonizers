#!/bin/bash
# Export the storage trays and their sliding lids, one STL each, into print/3d/storage/.
set -e
cd "$(dirname "$0")"
OS=/Applications/OpenSCAD.app/Contents/MacOS/OpenSCAD
OUT=../../print/3d/storage
mkdir -p "$OUT"
for p in island cards tokens goods settlements lid_cards lid_tokens lid_goods lid_settlements; do
  "$OS" -q -D "part=\"$p\"" -o "$OUT/storage_$p.stl" storage.scad
  echo "$OUT/storage_$p.stl"
done
