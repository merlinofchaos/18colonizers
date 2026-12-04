// 18Colonizers: storage. Trays that fill one layer of a box, with the boards, charters, player aids and rulebook
// lying flat on top. Each lidded tray has a sliding lid, so it can sit on the table as a supply tray during play.
// Export each with  -D 'part="..."'  (see make-storage.sh). Units are millimetres.
// The sliding lid's proportions (wall, lid, rail, clearance) come from "Remixed Parameterized Box V2 w/Latching Lid"
// by c_sharper (https://www.thingiverse.com/thing:4063310), licensed CC BY 4.0, as used in the designer's 1862
// organizer; the trays themselves are written for this game.
//   island        no lid: the six sea frame sections stacked, and a well for the hex bag (24 hexes, two stacks of 12)
//   cards         72 certificates | 35 harvesters | 7 privates, a finger notch in each
//   (token, goods and settlement compartments have a rounded ramp up one wall, the goods troughs up both)
//   tokens        a 4 x 3 grid: 8 company wells (4 markers, share price and revenue tokens), 2 par disc wells,
//                 round and priority markers, the bandit standing
//   goods         half height: five rows, one per good, each split: 8 large cubes | 26 small
//   settlements   half height: villages | towns / cities | roads; the goods tray stacks on it
//   lid_cards, lid_tokens, lid_goods, lid_settlements   the sliding lids
//   layout        every tray in place in the box, the board layer above (a check, not a print)

part = "layout";

W = 1.2;        // outer wall
D = 1.2;        // divider
F = 1.2;        // floor
H = 40;         // every tray is this tall, lid included, so the layer is flat
LID = 2.2;      // lid thickness
TOL = 0.3;      // lid clearance, each way
RAIL = 1.4;     // how far the lid slot runs into the long walls
LIP = 1.0;      // wall above the lid slot
BOX = [285, 222];   // the box's inside: a Letter rulebook (216 x 279) lies on top
BOARDS = 25;        // the flat layer on top: 5 mounted boards at 2.2 mm, 13 laminated sheets, the rulebook

function sum(v, n = -1) = let(k = n < 0 ? len(v) : n) k == 0 ? 0 : v[k - 1] + sum(v, k - 1);
function outer(v) = sum(v) + D * (len(v) - 1) + 2 * W;
function slot_z(h) = h - LIP - LID - TOL;   // the bottom of the lid slot in a tray h tall; dividers stop below it
SLOT_Z = slot_z(H);
HALF = H / 2;   // the shallow trays: two stacked fill the height of one

// compartments xs (along x) by ys (along y). lid: a sliding lid along x, entering at the +x end.
// notch: a finger notch in the -y wall over each compartment (cards lie flat and are lifted out from the side)
module tray(xs, ys, lid = true, notch = false, h = H) {
  X = outer(xs);
  Y = outer(ys);
  difference() {
    cube([X, Y, h]);
    for (i = [0:len(xs) - 1], j = [0:len(ys) - 1])
      translate([W + sum(xs, i) + D * i, W + sum(ys, j) + D * j, F]) cube([xs[i], ys[j], h]);
    if (lid) {
      translate([W - RAIL, W - RAIL, slot_z(h)]) cube([X, Y - 2 * (W - RAIL), LID + TOL]);   // the slot
      translate([X - W - 0.01, W, slot_z(h)]) cube([W + 0.02, Y - 2 * W, h]);                 // open at +x
    }
    if (notch) for (i = [0:len(xs) - 1])
      translate([W + sum(xs, i) + D * i + xs[i] / 2, -0.01, 0]) rotate([-90, 0, 0])   // a slot nearly to the floor, round at the bottom
        hull() for (z = [-(F + 6 + 11), -(h + 20)]) translate([0, z, 0]) cylinder(r = 11, h = W + 0.02, $fn = 64);
  }
}
// the dividers in tray() are the uncut material between compartments, full height; with a lid they are trimmed:
// ramps: 0 none, 1 a rounded ramp along each compartment's -y wall, 2 along both y walls (a U-shaped trough).
// Pieces slide up the curve and out under a finger instead of sticking in the corner.
module trimmed(xs, ys, lid = true, notch = false, ramps = 0, r = 12, h = H) {
  X = outer(xs);
  Y = outer(ys);
  difference() {
    tray(xs, ys, lid, notch, h);
    if (lid) translate([W, W, slot_z(h) - 0.4]) cube([X - 2 * W, Y - 2 * W, h]);
  }
  if (ramps > 0) for (i = [0:len(xs) - 1], j = [0:len(ys) - 1]) {
    x0 = W + sum(xs, i) + D * i;
    y0 = W + sum(ys, j) + D * j;
    rr = min(r, ramps == 2 ? ys[j] / 2 : ys[j] * 0.6);
    translate([x0, y0, F]) ramp(xs[i], rr);
    if (ramps == 2) translate([x0 + xs[i], y0 + ys[j], F]) rotate([0, 0, 180]) ramp(xs[i], rr);
  }
}
// a concave fillet along x, filling the corner between the floor and the wall at y = 0
module ramp(len, r) difference() {
  cube([len, r, r]);
  translate([-1, r, r]) rotate([0, 90, 0]) cylinder(r = r, h = len + 2, $fn = 96);
}
// The lid: a hex lattice inside a 4 mm border (holes 6 mm across, 2 mm ribs, as in the designer's 1862 lids), which
// uses less filament and echoes the island; solid for 14 mm at the open end, where the grip is.
HEX_HOLE = 6;
HEX_RIB = 2;
module hex_holes(w, d) {
  px = HEX_HOLE + HEX_RIB;
  py = px / cos(30) * 1.5;
  for (x = [0:px:w + px], y = [0:py:d + py], k = [0, 1])
    translate([x + k * px / 2, y + k * py / 2, 0]) rotate([0, 0, 30]) cylinder(r = HEX_HOLE / cos(30) / 2, h = 10, $fn = 6);
}
module lid(xs, ys, pattern = true) {
  X = outer(xs);
  Y = outer(ys);
  L = X - (W - RAIL) - TOL;
  Wd = Y - 2 * (W - RAIL) - 2 * TOL;
  difference() {
    cube([L, Wd, LID - 0.1]);
    if (pattern) intersection() {
      translate([4, 4, -1]) cube([L - 4 - 14, Wd - 8, LID + 2]);
      translate([4, 4, -2]) hex_holes(L, Wd);
    }
  }
  translate([L - 3, 0, 0]) cube([3, Wd, LID + 1.2]);   // a grip at the open end
}

// ---- the trays: inner compartment sizes from the pieces (see components.md)
ISLAND = [[169.5], [62, 84]];                  // sea frame 168 x 60.3 (6 x 3 mm); hexes 78 across, two stacks of 12
CARDS = [[47, 47, 91], [65.5]];              // 63 x 44 cards lie flat; privates 63 x 88
TOKENS = [[19.5, 19.5, 19.5, 19.5], [19.5, 19.5, 19.5]];
// goods and settlements: half height and stacked (settlements below), so each is shallow and wide
GOODS = [[50, 58.2], [27.48, 27.48, 27.48, 27.48, 27.48]];   // a row per good: 8 large cubes | 26 small
SETTLE = [[54.1, 54.1], [70.5, 70.5]];                         // villages, towns / cities, roads

module place(i) {
  // the layout: cards and tokens along the back; the island tray front left; front right, the settlement tray with the
  // goods tray stacked on it (both half height)
  cx = outer(CARDS[0]);
  if (i == "cards") translate([0, BOX[1] - outer(CARDS[1]), 0]) children();
  if (i == "tokens") translate([cx + 1, BOX[1] - outer(TOKENS[1]), 0]) children();
  if (i == "island") children();
  if (i == "goods") translate([outer(ISLAND[0]) + 1, 0, HALF]) children();
  if (i == "settlements") translate([outer(ISLAND[0]) + 1, 0, 0]) children();
}

if (part == "island") trimmed(ISLAND[0], ISLAND[1], lid = false);
else if (part == "cards") trimmed(CARDS[0], CARDS[1], notch = true);
else if (part == "tokens") trimmed(TOKENS[0], TOKENS[1], ramps = 1);
else if (part == "goods") trimmed(GOODS[0], GOODS[1], ramps = 2, r = 8, h = HALF);
else if (part == "settlements") trimmed(SETTLE[0], SETTLE[1], ramps = 1, r = 10, h = HALF);
else if (part == "lid_cards") lid(CARDS[0], CARDS[1]);
else if (part == "lid_tokens") lid(TOKENS[0], TOKENS[1]);
else if (part == "lid_goods") lid(GOODS[0], GOODS[1]);
else if (part == "lid_settlements") lid(SETTLE[0], SETTLE[1]);
else if (part == "layout") {
  color("#B8AD9A") place("island") trimmed(ISLAND[0], ISLAND[1], lid = false);
  color("#A7675D") place("cards") trimmed(CARDS[0], CARDS[1], notch = true);
  color("#2F6B3A") place("tokens") trimmed(TOKENS[0], TOKENS[1], ramps = 1);
  color("#F7C700") place("goods") trimmed(GOODS[0], GOODS[1], ramps = 2, r = 8, h = HALF);
  color("#2A2B2E") place("settlements") trimmed(SETTLE[0], SETTLE[1], ramps = 1, r = 10, h = HALF);
  %translate([0, 0, H + 0.5]) cube([BOX[0], BOX[1], BOARDS]);   // the flat layer
  %translate([-2, -2, -2]) difference() { cube([BOX[0] + 4, BOX[1] + 4, H + BOARDS + 4]); translate([2, 2, 2]) cube([BOX[0], BOX[1], H + BOARDS + 10]); }
}

// sizes, to check the layout fits the box
echo(island = [outer(ISLAND[0]), outer(ISLAND[1])], cards = [outer(CARDS[0]), outer(CARDS[1])], tokens = [outer(TOKENS[0]), outer(TOKENS[1])],
     goods = [outer(GOODS[0]), outer(GOODS[1])], settlements = [outer(SETTLE[0]), outer(SETTLE[1])],
     back_row = outer(CARDS[0]) + 1 + outer(TOKENS[0]), front_row = outer(ISLAND[0]) + 1 + outer(GOODS[0]),
     depth_left = outer(ISLAND[1]) + 1 + outer(CARDS[1]), depth_right = max(outer(SETTLE[1]), outer(GOODS[1])) + 1 + outer(TOKENS[1]),
     shallow_depth = slot_z(HALF) - 0.4 - F);
