// 18Colonizers storage: every exported box in place, a check that they fill one 40 mm layer of a box 300 x 226 mm
// inside, with the boards, charters, player aids, privates and rulebook (about 25 mm) lying flat above.
// Run make-storage.sh first: this places the STLs it writes.
BOX = [300, 226];
H = 40;
S = "../../../print/3d/storage/";
// place a box (exported centered) by its footprint's lower corner; turned: rotated 90 degrees, so w and d are swapped
module at(f, x, y, z, w, d, turned = false) translate([x + w / 2, y + d / 2, z]) rotate([0, 0, turned ? 90 : 0]) import(str(S, f, ".stl"));
CW = 52.7; CD = 66.5;      // a company box, turned: 52.7 wide, 66.5 deep
back = 154.4 + 1;
color("#B8AD9A") at("island_tray", 0, 0, 0, 171.9, 154.4);
color("#2A2B2E") at("settlement_box", 172.9, 0, 0, 111.8, 149.4);
color("#F7C700") at("goods_box", 172.9, 0, 20, 111.8, 149.4);
for (i = [0:3], k = [0:1]) color(["#1056C6", "#FF0505", "#F8DE5B", "#1DD396", "#FF9100", "#622666", "#2A292B", "#FFFEFA"][2 * i + k])
  at("company_box", i * (CW + 1), back, k * 14, CW, CD, true);
color("#A7675D") at("harvester_box", 4 * (CW + 1), back, 0, CW, CD, true);
color("#2F6B3A") at("token_box", 5 * (CW + 1), back, 0, 21.9, 68.1);
%translate([0, 0, H + 0.5]) cube([BOX[0], BOX[1], 25]);
%translate([-2, -2, -2]) difference() { cube([BOX[0] + 4, BOX[1] + 4, H + 29]); translate([2, 2, 2]) cube([BOX[0], BOX[1], H + 40]); }
echo(back_row_width = 5 * (CW + 1) + 21.9, back_row_depth_needed = back + 68.1, box = BOX);
