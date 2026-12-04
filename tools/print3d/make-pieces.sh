#!/bin/bash
# Export the island pieces, one STL each, into print/3d/pieces/.
set -e
cd "$(dirname "$0")"
OS=/Applications/OpenSCAD.app/Contents/MacOS/OpenSCAD
OUT=../../print/3d/pieces
mkdir -p "$OUT"
for p in village town city road bandit marker token company_plate tokens_plate good_one good_five goods_ones_plate goods_fives_plate lumber_ones_plate lumber_fives_plate brick_ones_plate brick_fives_plate; do
  "$OS" -q -D "part=\"$p\"" -o "$OUT/$p.stl" pieces.scad
  echo "$OUT/$p.stl"
done
