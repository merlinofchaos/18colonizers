// 18Colonizers: a multi-colour print test for the island hexes.
// One object per part; export each with  -D 'part="..."'  (see make-hex-test.sh).
//   tile_body, tile_inlay   a full-size lumber hex: two layers, hidden knobs, corner wells, inlaid icon and name
//   ladder_body, ladder_inlay   text and line sizes, to find what the printer resolves
//   village   a village piece with a peg for the corner well, printed top down
// Units are millimetres. The tile is modelled face up; print it face down for the crispest colours.

part = "tile_body";

use <fonts/BarlowSemiCondensed-Bold.ttf>
FONT = "Barlow Semi Condensed:style=Bold";

L = 38;            // hex edge
T_LOW = 1.5;       // lower layer: knobs and sockets
T_TOP = 1.5;       // top layer: the face
INLAY = 0.6;       // depth of the coloured inlay (3 layers at 0.2)
CLR = 0.15;        // socket clearance around a knob
WELL_R = 3;        // corner well radius (three hexes make one round well)
WELL_D = 1.2;      // corner well depth
PEG_CLR = 0.2;     // peg is this much smaller in radius than the well

AP = L * cos(30);                  // centre to edge midpoint
KN = 0.09 * L;     // knob neck half-width
KR = 0.13 * L;     // knob head radius
KH = 0.17 * L;     // knob head centre, out from the edge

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

module icon2d(name, size) scale(size / 24) translate([-12, -12]) import(str("icons/", name, ".svg"));

module art2d() {
  translate([0, 5.6]) icon2d("lumber", 16);   // icon and name centred together on the hex
  translate([0, -10.2]) text("Lumber", size = 7, font = FONT, halign = "center", valign = "baseline");
}

module wells() for (k = [0:5]) rotate(30 + 60 * k) translate([L, 0, T_LOW + T_TOP - WELL_D]) cylinder(r = WELL_R, h = WELL_D + 1, $fn = 48);

module tile_full() { linear_extrude(T_LOW) lower2d(); translate([0, 0, T_LOW]) linear_extrude(T_TOP) hex2d(); }
module tile_inlay() translate([0, 0, T_LOW + T_TOP - INLAY]) linear_extrude(INLAY) art2d();
module tile_body() difference() { tile_full(); wells(); translate([0, 0, T_LOW + T_TOP - INLAY]) linear_extrude(INLAY + 1) art2d(); }

// the ladder: text at OpenSCAD sizes 3, 4, 5 and 6 mm (about the cap height plus a little), lines from 0.3 to 1.0 mm wide, icons at 8 and 12 mm
LW = 104; LH = 44; LT = 2;
module ladder2d() {
  for (i = [0:3]) translate([4, 4 + i * 10]) text(str("Lumber ", 3 + i, " mm $350"), size = 3 + i, font = FONT);
  for (i = [0:5]) translate([72 + i * 4.5, 22]) square([[0.3, 0.4, 0.5, 0.6, 0.8, 1.0][i], 16]);
  translate([78, 10]) icon2d("bread", 8);
  translate([92, 10]) icon2d("brick", 12);
}
module ladder_body() difference() { cube([LW, LH, LT]); translate([0, 0, LT - INLAY]) linear_extrude(INLAY + 1) ladder2d(); }
module ladder_inlay() translate([0, 0, LT - INLAY]) linear_extrude(INLAY) ladder2d();

// a village: a 14 mm disc, a shallow seat for one 10 mm marker, a peg for the corner well.
// Modelled upside down (top on the bed) so the peg needs no support.
module village() {
  H = 4;
  difference() {
    cylinder(d = 14, h = H, $fn = 72);
    translate([0, 0, -0.01]) cylinder(d = 10.4, h = 0.6, $fn = 72);
  }
  translate([0, 0, H]) cylinder(r = WELL_R - PEG_CLR, h = WELL_D - 0.2, $fn = 48);
}

if (part == "tile_body") tile_body();
else if (part == "tile_inlay") tile_inlay();
else if (part == "ladder_body") ladder_body();
else if (part == "ladder_inlay") ladder_inlay();
else if (part == "village") village();

// a coloured look at everything, for checking: openscad -D 'part="preview"' -o preview.png hex-test.scad
if (part == "preview") {
  color("#2F6B3A") tile_body(); color("white") tile_inlay();
  translate([-52, -100, 0]) { color("#2F6B3A") ladder_body(); color("white") ladder_inlay(); }
  translate([70, 20, 0]) color("#d8cfb8") village();
}
