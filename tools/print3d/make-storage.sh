#!/bin/bash
# Export the storage boxes and their lids (the 1862 box template, latching sliding lids) into print/3d/storage/.
set -e
cd "$(dirname "$0")/storage"
OS=/Applications/OpenSCAD.app/Contents/MacOS/OpenSCAD
OUT=../../../print/3d/storage
mkdir -p "$OUT"
rm -f "$OUT"/*.stl
for b in island_tray goods_box settlement_box company_box; do
  "$OS" -q -D 'Objects="Box"' -o "$OUT/$b.stl" $b.scad
  "$OS" -q -D 'Objects="Lid"' -o "$OUT/${b}_lid.stl" $b.scad
  echo "$OUT/$b.stl + lid"
done
# the harvester box: the company box made taller. The 24 par discs and the round marker lie under 16 mm rails (three
# deep); the 35 harvesters and 7 privates rest on the rails; the scoops reach the rail top
H='-D railHeight=16 -D rampHeight=14 -D z_size=35.8 -D scoopDepth=17'
"$OS" -q $H -D 'Objects="Box"' -o "$OUT/harvester_box.stl" company_box.scad
"$OS" -q $H -D 'Objects="Lid"' -o "$OUT/harvester_box_lid.stl" company_box.scad
echo "$OUT/harvester_box.stl + lid"
