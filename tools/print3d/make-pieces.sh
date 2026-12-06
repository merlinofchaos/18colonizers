#!/bin/bash
# Export the island pieces, one STL each, into print/3d/pieces/.
set -e
cd "$(dirname "$0")"
OS=/Applications/OpenSCAD.app/Contents/MacOS/OpenSCAD
OUT=../../print/3d/pieces
mkdir -p "$OUT"
for p in village town city road bandit priority marker token company_plate tokens_plate round_marker good_one good_five goods_set lumber_set brick_set bread_set settlements_set roads_set; do
  "$OS" -q -D "part=\"$p\"" -o "$OUT/$p.stl" pieces.scad
  echo "$OUT/$p.stl"
done
