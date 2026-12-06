// 18Colonizers: the 3D-printed pieces that sit on the island.
// Export each with  -D 'part="..."'  (see make-pieces.sh). Units are millimetres.
//   village, town, city   settlements: a base as wide as the top, with three road channels, a peg for the corner well,
//                         and marker wells on top
//   road                  25 x 6 x 3 mm, square ends
//   bandit                the pawn from the TTS mod, 25 mm tall
//   priority              the priority marker: a top hat, 22 mm across, 19 mm tall
//   good_one, good_five   8 mm and 12 mm goods cubes; goods_set (plain), lumber_set, brick_set, bread_set: one good's
//                         26 small and 8 large cubes on one plate, in its color
//   marker, token         a 10 x 5 mm and a 12 x 5 mm disc for the stickers; company_plate (4 markers + its share price and revenue tokens), tokens_plate (24 par + 1 round)
//   edge_fit              a check, not a piece: two cities on the ends of one edge, a road between them
//
// Settlements are exported upside down (top face on the bed): the wide top then needs no support, and
// the marker wells print as clean recesses. Roads and the bandit print as they stand.

part = "city";

EDGE = 38;          // hex edge: corner to corner
MARKER = 10;        // company marker diameter
WELL_D = 10.8;      // a marker well: 0.4 mm a side over the 10 mm marker, so it drops in loose
WELL_DEPTH = 2.0;   // deep enough to hold a 5 mm marker
WALL = 1.8;         // rim round the wells
GAP = 1.6;          // between two wells
BASE_D = 12;        // the solid core round the peg; roads stop just short of it
BASE_H = 3.5;       // the top starts above the road
TOP_H = 3.2;        // leaves a 1.2 mm floor under the wells
PEG_D = 5.8;        // fits the 6 mm corner well (3 hexes x a third each) with 0.1 mm a side
PEG_H = 1.1;        // the well is 1.2 deep
CHANNEL = [6.8, 3.4];   // road channels under the top: width, height (a road is 6 x 3)
ROAD = [25, 6, 3];
CLEAR = 0.5;        // road end to settlement base

// a road must fit between two settlement bases on one edge
assert(ROAD[0] + BASE_D + 2 * CLEAR <= EDGE, "the road is too long to fit between two settlements");
assert(ROAD[2] < BASE_H, "the road must pass under the settlement tops");
assert(CHANNEL[0] > ROAD[1] && CHANNEL[1] > ROAD[2] && CHANNEL[1] < BASE_H, "a road must fit its channel");

// marker well centers
PITCH = WELL_D + GAP;
function wells(kind) =
  kind == "village" ? [[0, 0]] :
  kind == "town" ? [[-PITCH / 2, 0], [PITCH / 2, 0]] :
  [for (k = [0:2]) let(a = 90 + 120 * k, r = PITCH / sqrt(3)) [r * cos(a), r * sin(a)]];

module outline(kind) offset(r = WELL_D / 2 + WALL, $fn = 72) hull() for (p = wells(kind)) translate(p) circle(r = 0.01);

// modeled in play orientation: peg below z = 0, base from 0 to BASE_H, the top above it
// the three edges leave a corner 120 degrees apart; the channels run along them, between the city's lobes
function channels(kind) = [for (k = [0:2]) (kind == "city" ? 30 : 90) + 120 * k];
module settlement(kind) {
  translate([0, 0, -PEG_H]) cylinder(d = PEG_D, h = PEG_H + 0.01, $fn = 48);
  difference() {
    linear_extrude(BASE_H + 0.01) outline(kind);
    for (a = channels(kind)) rotate(a) translate([BASE_D / 2, -CHANNEL[0] / 2, -1]) cube([40, CHANNEL[0], CHANNEL[1] + 1]);
  }
  difference() {
    translate([0, 0, BASE_H]) linear_extrude(TOP_H) outline(kind);
    for (p = wells(kind)) translate([p[0], p[1], BASE_H + TOP_H - WELL_DEPTH]) cylinder(d = WELL_D, h = WELL_DEPTH + 1, $fn = 72);
  }
}
module print_settlement(kind) translate([0, 0, BASE_H + TOP_H]) rotate([180, 0, 0]) settlement(kind);

module road() translate([-ROAD[0] / 2, -ROAD[1] / 2, 0]) cube(ROAD);

// the mod's pawn profile (height 1.03), scaled to 25 mm
PAWN = 25 / 1.03;
pawn = concat([[0, 0], [0.34, 0], [0.34, 0.07], [0.3, 0.1], [0.27, 0.12], [0.2, 0.16], [0.15, 0.3], [0.12, 0.5], [0.11, 0.6], [0.19, 0.63], [0.19, 0.67], [0.11, 0.69]],
              [for (i = [0:8]) let(a = -90 + 180 * (i + 1) / 10) [0.17 * cos(a), 0.86 + 0.17 * sin(a)]],
              [[0.001, 1.03], [0, 1.03]]);
module bandit() rotate_extrude($fn = 96) scale(PAWN) polygon(pawn);

// the priority marker: a robber baron's top hat, turned from the same (radius, height) profile as the mod's tophat.obj
// (tools/gen-art.mjs): a brim flat on the bed, a raised band, a crown flaring a little to the top. 22 mm across, 19 mm tall.
HAT = 22;
hat = [[0.5, 0], [0.5, 0.07], [0.325, 0.07], [0.325, 0.21], [0.305, 0.21], [0.33, 0.86]];
module priority_hat() rotate_extrude($fn = 96) scale(HAT) polygon(concat([[0, 0]], hat, [[0, hat[len(hat) - 1][1]]]));

// discs for the stickers (print/stickers): 10 mm company markers, 12 mm share price tokens, par discs and the round marker.
// The sticker is 1 mm smaller across than its disc.
MARKER_DISC = [10, 5];      // diameter, height
TOKEN_DISC = [12, 5];
ROUND_DISC = [12, 10];     // the round marker: twice a par disc's height, so it stands out on the round track
module disc(dh) cylinder(d = dh[0], h = dh[1], $fn = 96);
module plate(dh, n, cols) for (i = [0:n - 1]) translate([(i % cols) * (dh[0] + 3), floor(i / cols) * (dh[0] + 3), 0]) disc(dh);

// goods: a small cube is 1 good, a large cube 5. Edges chamfered so they print cleanly and feel like wooden cubes.
CUBE_ONE = 8;
CUBE_FIVE = 12;
CHAMFER = 0.6;
module cube_c(s, c = CHAMFER) hull() {
  translate([c, c, 0]) cube([s - 2 * c, s - 2 * c, s]);
  translate([c, 0, c]) cube([s - 2 * c, s, s - 2 * c]);
  translate([0, c, c]) cube([s, s - 2 * c, s - 2 * c]);
}
// every settlement on one plate, in one filament: 12 villages, 6 towns and 3 cities, each upside down as it prints
module settlements_set() {
  for (i = [0:11]) translate([(i % 6) * 20, floor(i / 6) * 20, 0]) print_settlement("village");
  for (i = [0:5]) translate([(i % 3) * 34 + 4, 2 * 20 + 6 + floor(i / 3) * 20, 0]) print_settlement("town");
  for (i = [0:2]) translate([i * 34 + 4, 4 * 20 + 14, 0]) print_settlement("city");
}
// all 40 roads on one plate: 4 columns of 10
module roads_set() for (i = [0:39]) translate([(i % 4) * (ROAD[0] + 3), floor(i / 4) * (ROAD[1] + 3), 0]) road();
// one good's cubes on one plate, in its filament: 26 small (25 + 1 price marker) in a 7 x 4 block, 8 large in a
// 4 x 2 block beside them, about 77 x 77 mm
module goods_cube(kind, s) if (kind == "lumber") cube_grain(s); else if (kind == "brick") cube_brick(s); else if (kind == "bread") cube_bread(s); else cube_c(s);
module goods_set(kind) {
  for (i = [0:25]) translate([(i % 7) * (CUBE_ONE + 3), floor(i / 7) * (CUBE_ONE + 3), 0]) goods_cube(kind, CUBE_ONE);
  for (i = [0:7]) translate([(i % 4) * (CUBE_FIVE + 3) + 18, 4 * (CUBE_ONE + 3) + 2 + floor(i / 4) * (CUBE_FIVE + 3), 0]) goods_cube(kind, CUBE_FIVE);
}
module cube_plate(s, n, cols) for (i = [0:n - 1]) translate([(i % cols) * (s + 3), floor(i / cols) * (s + 3), 0]) cube_c(s);
// Lumber: wood grain, so the cube reads as wood by touch and shape, not by color alone (red-green color blindness
// makes a green cube and a red one look alike). Vertical grain on the four sides, where the grooves come from the
// nozzle's path and print crisp; growth rings on top, the end of a log; the bottom stays flat, on the bed.
GRAIN_W = 0.6;      // groove width: at least the 0.4 nozzle's line, so the slicer leaves a clean gap
GRAIN_D = 0.45;     // groove depth
module cube_grain(s, w = GRAIN_W, d = GRAIN_D) {
  m = CHAMFER + 0.5;                      // grooves stop short of the chamfered edges, which stay crisp
  at = s < 10 ? [0.3, 0.52, 0.74] : [0.22, 0.4, 0.58, 0.76];   // a little uneven, as grain is
  difference() {
    cube_c(s);
    for (k = [0:3]) translate([s / 2, s / 2, 0]) rotate([0, 0, 90 * k]) translate([-s / 2, -s / 2, 0])
      for (i = [0:len(at) - 1]) translate([at[i] * s + (k % 2 ? 0.25 : 0) - w / 2, -d, m]) cube([w, 2 * d, s - 2 * m]);
    // growth rings, slightly off center as in a real log, and the pith
    translate([s * 0.48, s * 0.52, s - d]) for (r = [0.17, 0.31] * s) difference() {
      cylinder(r = r + w / 2, h = 2 * d, $fn = 64);
      translate([0, 0, -0.1]) cylinder(r = r - w / 2, h = 2 * d + 0.2, $fn = 64);
    }
    translate([s * 0.48, s * 0.52, s - d]) cylinder(r = w * 0.7, h = 2 * d, $fn = 24);
  }
}
module grain_plate(s, n, cols) for (i = [0:n - 1]) translate([(i % cols) * (s + 3), floor(i / cols) * (s + 3), 0]) cube_grain(s);
// Brick: a brick wall in running bond, the second good told apart by shape (red and green look alike to many
// color-blind players). On the four sides, mortar lines between courses and short joints staggered course to course;
// on top, a smaller running bond; the bottom stays flat. Grooves as the wood grain's (GRAIN_W, GRAIN_D).
module cube_brick(s, w = GRAIN_W, d = GRAIN_D) {
  m = CHAMFER + 0.5;                              // grooves stop short of the chamfered edges
  n = s < 10 ? 3 : 4;                             // courses up each side
  hc = (s - 2 * m) / n;                           // course height
  difference() {
    cube_c(s);
    for (k = [0:3]) translate([s / 2, s / 2, 0]) rotate([0, 0, 90 * k]) translate([-s / 2, -s / 2, 0]) {
      // mortar lines between the courses
      for (c = [1:n - 1]) translate([m, -d, m + c * hc - w / 2]) cube([s - 2 * m, 2 * d, w]);
      // joints: one in the middle of the odd courses, two at the quarters of the even ones (running bond)
      for (c = [0:n - 1]) for (x = (c % 2 == 0) ? [0.5] : [0.25, 0.75])
        translate([x * s - w / 2, -d, m + c * hc + (c == 0 ? 0 : w / 2)]) cube([w, 2 * d, hc - (c == 0 ? w / 2 : w) - (c == n - 1 ? 0 : w / 2) + (c == n - 1 ? 0 : 0)]);
    }
    // the top: three rows of bricks in running bond
    translate([0, 0, s - d]) {
      for (r = [1:2]) translate([m, m + r * (s - 2 * m) / 3 - w / 2, 0]) cube([s - 2 * m, w, 2 * d]);
      for (r = [0:2]) for (x = (r % 2 == 0) ? [0.5] : [0.3, 0.7])
        translate([x * s - w / 2, m + r * (s - 2 * m) / 3, 0]) cube([w, (s - 2 * m) / 3, 2 * d]);
    }
  }
}
module brick_plate(s, n, cols) for (i = [0:n - 1]) translate([(i % cols) * (s + 3), floor(i / cols) * (s + 3), 0]) cube_brick(s);
// a test: brick cubes small and large, with a wood-grain and a plain cube of each size beside them for comparison
module brick_test() {
  translate([0, 0, 0]) cube_brick(CUBE_ONE);
  translate([0, 14, 0]) cube_brick(CUBE_FIVE);
  translate([15, 0, 0]) cube_grain(CUBE_ONE);
  translate([15, 14, 0]) cube_grain(CUBE_FIVE);
  translate([30, 0, 0]) cube_c(CUBE_ONE);
  translate([30, 14, 0]) cube_c(CUBE_FIVE);
}
// Bread: a baker's score. Diagonal slashes across the four sides, the one direction the other textures don't use
// (wood grain is vertical, brick horizontal and vertical); three curved slashes across the top, like a scored loaf.
module cube_bread(s, w = GRAIN_W, d = GRAIN_D) {
  m = CHAMFER + 0.5;
  at = s < 10 ? [-0.3, 0, 0.3] : [-0.36, -0.12, 0.12, 0.36];   // offsets of the slashes along the face, as fractions of s
  difference() {
    cube_c(s);
    for (k = [0:3]) translate([s / 2, s / 2, 0]) rotate([0, 0, 90 * k]) translate([-s / 2, -s / 2, 0])
      intersection() {
        translate([m, -d, m]) cube([s - 2 * m, 2 * d, s - 2 * m]);       // stay inside the face, clear of the edges
        for (a = at) translate([s / 2 + a * s, 0, s / 2]) rotate([0, 45, 0]) cube([w, 4 * d, 2 * s], center = true);
      }
    // the top: three curved slashes, arcs of a large circle, side by side
    intersection() {
      translate([m, m, s - d]) cube([s - 2 * m, s - 2 * m, 2 * d]);
      for (i = [-1:1]) translate([s / 2 + i * s * 0.26 - 1.2 * s, s / 2, s - d]) difference() {
        cylinder(r = 1.2 * s + w / 2, h = 2 * d, $fn = 180);
        translate([0, 0, -0.1]) cylinder(r = 1.2 * s - w / 2, h = 2 * d + 0.2, $fn = 180);
      }
    }
  }
}
module bread_plate(s, n, cols) for (i = [0:n - 1]) translate([(i % cols) * (s + 3), floor(i / cols) * (s + 3), 0]) cube_bread(s);
// a test: bread cubes small and large, beside brick and wood grain
module bread_test() {
  translate([0, 0, 0]) cube_bread(CUBE_ONE);
  translate([0, 14, 0]) cube_bread(CUBE_FIVE);
  translate([15, 0, 0]) cube_brick(CUBE_ONE);
  translate([15, 14, 0]) cube_brick(CUBE_FIVE);
  translate([30, 0, 0]) cube_grain(CUBE_ONE);
  translate([30, 14, 0]) cube_grain(CUBE_FIVE);
}
// a test: groove widths 0.5, 0.6 and 0.8 mm (left to right), small cubes in front, large behind; a plain cube of each
// size at the right end for comparison
module grain_test() {
  for (j = [0:2]) {
    translate([j * 15, 0, 0]) cube_grain(CUBE_ONE, [0.5, 0.6, 0.8][j]);
    translate([j * 15, 14, 0]) cube_grain(CUBE_FIVE, [0.5, 0.6, 0.8][j]);
  }
  translate([45, 0, 0]) cube_c(CUBE_ONE);
  translate([45, 14, 0]) cube_c(CUBE_FIVE);
}

module edge_fit() {
  color("#d8cfb8") rotate(-30) settlement("city");                       // turned so a channel lies along the edge
  color("#d8cfb8") translate([EDGE, 0, 0]) rotate(30) settlement("city");
  color("#8A5C45") translate([EDGE / 2, 0, 0]) road();
  color("#2F6B3A", 0.5) translate([-6, -14, -1.5]) cube([EDGE + 12, 28, 1.5]);
}

if (part == "village" || part == "town" || part == "city") print_settlement(part);
else if (part == "road") road();
else if (part == "bandit") bandit();
else if (part == "priority") priority_hat();
else if (part == "edge_fit") edge_fit();
else if (part == "marker") disc(MARKER_DISC);
else if (part == "token") disc(TOKEN_DISC);
else if (part == "company_plate") { plate(MARKER_DISC, 4, 4); for (k = [0, 1]) translate([4 * (MARKER_DISC[0] + 3) + 1, k * (TOKEN_DISC[0] + 3), 0]) disc(TOKEN_DISC); }   // one company, in its color: 4 markers, its share price token and its revenue token
else if (part == "good_one") cube_c(CUBE_ONE);
else if (part == "good_five") cube_c(CUBE_FIVE);
else if (part == "settlements_set") settlements_set();   // granite: 12 villages, 6 towns, 3 cities
else if (part == "roads_set") roads_set();               // earth brown: 40 roads
else if (part == "goods_set") goods_set("plain");      // gold (silk) and iron (sparkle black): plain cubes
else if (part == "lumber_set") goods_set("lumber");    // wood grain
else if (part == "brick_set") goods_set("brick");      // brick wall
else if (part == "bread_set") goods_set("bread");      // baker's score
else if (part == "grain_test") grain_test();
else if (part == "brick_test") brick_test();
else if (part == "bread_test") bread_test();

else if (part == "round_marker") disc(ROUND_DISC);                 // the round marker alone, to reprint just it
else if (part == "tokens_plate") { plate(TOKEN_DISC, 24, 8); translate([0, 3 * (TOKEN_DISC[0] + 3), 0]) disc(ROUND_DISC); }  // 24 par discs + the round marker, taller (share price tokens are on the company plates)
