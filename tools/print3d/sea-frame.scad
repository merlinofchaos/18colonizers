// 18Colonizers: the sea frame round the 19-hex island, in six sections, one per side of the island.
// It shares the hexes' geometry (hexes.scad): the same two 1.5 mm layers, knobs and sockets in the lower
// layer, and the outer part of every coastal corner well, so a settlement's peg sits as well on the coast
// as inland. Each section locks onto the coastal hexes it borders; the sections only butt against each other.
// Export each with  -D 'part="<side>"'  (see make-sea-frame.sh). Units are millimeters. Modeled face up.

include <hexes.scad>
part = "east";

W = 16;            // frame width beyond the island's outermost corners (a knob reaches 11.4 mm out)
ROUND = 6;         // rounding of the frame's outer corners

// the island: rows of 3, 4, 5, 4, 3 pointy-top hexes
RS = 2 * AP;       // center to center
CENTERS = [for (r = [-2:2]) let(n = 5 - abs(r)) for (i = [0:n - 1]) [(i - (n - 1) / 2) * RS, -r * 1.5 * L]];
function has(p) = len([for (c = CENTERS) if (norm(c - p) < 1) 1]) > 0;
function dir(a) = [cos(a), sin(a)];
// coastal edges: [hex center, edge direction] with no hex beyond
COAST = [for (c = CENTERS) for (a = [0:60:300]) if (!has(c + RS * dir(a))) [c, a]];
// coastal corners: a corner (at 30 + 60k from its hex) with a missing hex on either side of it
CORNERS = [for (c = CENTERS) for (v = [30:60:330]) if (!has(c + RS * dir(v - 30)) || !has(c + RS * dir(v + 30))) c + L * dir(v)];

module island2d() for (c = CENTERS) translate(c) hex2d();
module outer2d() offset(r = ROUND, $fn = 48) offset(delta = W - ROUND) hull() island2d();

// a hex knob edge (0, 60, 300) on the coast needs a socket in the frame; a socket edge (120, 180, 240) a knob
function knob_edge(a) = a == 0 || a == 60 || a == 300;
module frame_lower2d() difference() {
  union() {
    difference() { outer2d(); island2d(); }
    for (e = COAST) if (!knob_edge(e[1])) translate(e[0]) rotate(e[1]) translate([AP, 0]) rotate(180) knob2d();
  }
  for (e = COAST) if (knob_edge(e[1])) translate(e[0]) rotate(e[1]) translate([AP, 0]) knob2d(CLR);
}
module frame_top2d() difference() { outer2d(); island2d(); }

module frame() difference() {
  union() { linear_extrude(T_LOW) frame_lower2d(); translate([0, 0, T_LOW]) linear_extrude(T_TOP) frame_top2d(); }
  for (p = CORNERS) translate([p[0], p[1], T_LOW + T_TOP - WELL_D]) cylinder(r = WELL_R, h = WELL_D + 1, $fn = 48);
}

// the sections: wedges centered on the island's six corner hexes (0, 60, ... degrees), cut at 30, 90, ...
// Each cut runs through a single hex's outermost corner, clear of every knob and socket.
SIDES = [["east", 0], ["northeast", 60], ["northwest", 120], ["west", 180], ["southwest", 240], ["southeast", 300]];
module wedge(a) polygon([[0, 0], 400 * dir(a - 30), 400 * dir(a), 400 * dir(a + 30)]);
module section(a) intersection() { frame(); translate([0, 0, -1]) linear_extrude(T_LOW + T_TOP + 2) wedge(a); }

// laid out for printing: the section's own center moved to the origin, turned to lie along x
module print_section(a) rotate(90 - a) translate(-concat(140 * dir(a), [0])) section(a);

for (s = SIDES) if (part == s[0]) print_section(s[1]);
if (part == "frame_preview") {
  color("#0353BA") frame();
  for (c = CENTERS) translate(c) color("#d8d0b8", 0.6) linear_extrude(T_LOW + T_TOP) offset(delta = -0.3) hex2d();
}
if (part == "sections_preview") for (s = SIDES) translate(concat(8 * dir(s[1]), [0])) color(s[1] % 120 == 0 ? "#0353BA" : "#4A7FD0") section(s[1]);

// the mod's sea frame (tools/gen-art.mjs): the band alone, flat, in hex-edge units, 1 unit thick and centered on z = 0
if (part == "tts_band") scale([1 / L, 1 / L, 1]) linear_extrude(1, center = true) frame_top2d();
