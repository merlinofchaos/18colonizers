// 18Colonizers: the island hexes, one per good. The geometry is the hex print test's (hex-test.scad), which passed:
// two layers, hidden knobs and sockets, corner wells for the settlement pegs, and the icon and name inlaid
// in a second color. Export each with  -D 'good="..."' -D 'part="body"|"inlay"'  (see make-hexes.sh).
// Load a good's body and inlay together in the slicer as one multi-part object (they share coordinates).
// Units are millimeters. Modeled face up, as the test was.

good = "lumber";
part = "body";

use <fonts/BarlowSemiCondensed-Bold.ttf>
FONT = "Barlow Semi Condensed:style=Bold";

L = 38;            // hex edge
T_LOW = 1.5;       // lower layer: knobs and sockets
T_TOP = 1.5;       // top layer: the face
INLAY = 0.6;       // depth of the colored inlay (3 layers at 0.2)
CLR = 0.15;        // socket clearance around a knob
WELL_R = 3;        // corner well radius (three hexes make one round well)
WELL_D = 1.2;      // corner well depth

AP = L * cos(30);  // center to edge midpoint
KN = 0.09 * L;     // knob neck half-width
KR = 0.13 * L;     // knob head radius
KH = 0.17 * L;     // knob head center, out from the edge

NAMES = [["brick", "Brick"], ["lumber", "Lumber"], ["bread", "Bread"], ["iron", "Iron"], ["gold", "Gold"]];
function name_of(g) = [for (n = NAMES) if (n[0] == g) n[1]][0];
assert(name_of(good) != undef, str("unknown good: ", good));

module hex2d() rotate(30) circle(r = L, $fn = 6);

module knob2d(c = 0) {
  translate([-0.5, -KN - c]) square([KH + 0.5, 2 * (KN + c)]);
  translate([KH, 0]) circle(r = KR + c, $fn = 72);
}

// knobs on the three right-hand edges, sockets on the three left-hand edges
module lower2d() difference() {
  union() { hex2d(); for (a = [0, 60, -60]) rotate(a) translate([AP, 0]) knob2d(); }
  for (a = [180, 120, 240]) rotate(a) translate([AP, 0]) rotate(180) knob2d(CLR);
}

module icon2d(g, size) scale(size / 24) translate([-12, -12]) import(str("icons/", g, ".svg"));

module art2d(g) {
  translate([0, 5.6]) icon2d(g, 16);   // icon and name centered together on the hex
  translate([0, -10.2]) text(name_of(g), size = 7, font = FONT, halign = "center", valign = "baseline");
}

module wells() for (k = [0:5]) rotate(30 + 60 * k) translate([L, 0, T_LOW + T_TOP - WELL_D]) cylinder(r = WELL_R, h = WELL_D + 1, $fn = 48);

module tile_full() { linear_extrude(T_LOW) lower2d(); translate([0, 0, T_LOW]) linear_extrude(T_TOP) hex2d(); }
module inlay(g) translate([0, 0, T_LOW + T_TOP - INLAY]) linear_extrude(INLAY) art2d(g);
module body(g) difference() { tile_full(); wells(); translate([0, 0, T_LOW + T_TOP - INLAY]) linear_extrude(INLAY + 1) art2d(g); }

// the print colors, as in print/inventory/3d-print.csv
COLORS = [["brick", "#A7675D", "white"], ["lumber", "#2F6B3A", "white"], ["bread", "#D7A86A", "#50311E"],
          ["iron", "#2A2B2E", "white"], ["gold", "#F7C700", "#8A5C45"]];

if (part == "body") body(good);
else if (part == "inlay") inlay(good);
// all five in color, for checking:  openscad -D 'part="preview"' -o preview.png hexes.scad
else if (part == "preview") for (i = [0:4]) let(c = COLORS[i]) translate([(i % 3) * 2 * L * 1.05, -floor(i / 3) * 2 * L, 0]) {
  color(c[1]) body(c[0]); color(c[2]) inlay(c[0]);
}
