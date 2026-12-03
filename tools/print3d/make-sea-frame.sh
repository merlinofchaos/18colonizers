#!/bin/bash
# Export the sea frame, one STL per section, into print/3d/sea-frame/.
set -e
cd "$(dirname "$0")"
OS=/Applications/OpenSCAD.app/Contents/MacOS/OpenSCAD
OUT=../../print/3d/sea-frame
mkdir -p "$OUT"
for s in east northeast northwest west southwest southeast; do
  "$OS" -q -D "part=\"$s\"" -o "$OUT/sea_frame_$s.stl" sea-frame.scad
  echo "$OUT/sea_frame_$s.stl"
done
