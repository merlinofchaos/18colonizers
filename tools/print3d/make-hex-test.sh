#!/bin/bash
# Export the hex print test, one STL per part, into print/3d/hex-test/.
set -e
cd "$(dirname "$0")"
OS=/Applications/OpenSCAD.app/Contents/MacOS/OpenSCAD
OUT=../../print/3d/hex-test
mkdir -p "$OUT"
for p in tile_body tile_inlay ladder_body ladder_inlay village; do
  "$OS" -q -D "part=\"$p\"" -o "$OUT/$p.stl" hex-test.scad
  echo "$OUT/$p.stl"
done
