#!/bin/bash
# Export the island hexes: a body and an inlay STL per good, into print/3d/hexes/.
set -e
cd "$(dirname "$0")"
OS=/Applications/OpenSCAD.app/Contents/MacOS/OpenSCAD
OUT=../../print/3d/hexes
mkdir -p "$OUT"
for g in lumber bread meat brick iron; do
  for p in body inlay; do
    "$OS" -q -D "good=\"$g\"" -D "part=\"$p\"" -o "$OUT/hex_${g}_$p.stl" hexes.scad
    echo "$OUT/hex_${g}_$p.stl"
  done
done
