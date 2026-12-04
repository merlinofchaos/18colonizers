#!/bin/bash
# Export the storage boxes and their lids (the 1862 box template, latching sliding lids) into print/3d/storage/.
set -e
cd "$(dirname "$0")/storage"
OS=/Applications/OpenSCAD.app/Contents/MacOS/OpenSCAD
OUT=../../../print/3d/storage
mkdir -p "$OUT"
rm -f "$OUT"/*.stl
for b in island_tray goods_box settlement_box token_box company_box; do
  "$OS" -q -D 'Objects="Box"' -o "$OUT/$b.stl" $b.scad
  "$OS" -q -D 'Objects="Lid"' -o "$OUT/${b}_lid.stl" $b.scad
  echo "$OUT/$b.stl + lid"
done
# the harvester box: the company box without its rails or scoops, deep enough for 35 cards
H='-D tokenShelf=false -D addScurve=false -D z_size=17.3'
"$OS" -q $H -D 'Objects="Box"' -o "$OUT/harvester_box.stl" company_box.scad
"$OS" -q $H -D 'Objects="Lid"' -o "$OUT/harvester_box_lid.stl" company_box.scad
echo "$OUT/harvester_box.stl + lid"
