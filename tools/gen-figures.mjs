#!/usr/bin/env node
// gen-figures.mjs: the rulebook's figures, composed from the game's own geometry and art (no photographs).
//   node tools/gen-figures.mjs [name ...]     writes rulebook/figures/<name>.png (all of them by default)
// Island figures use the island's real hex and corner layout (tools/lib.mjs), the goods colors and icons, the
// settlements' shapes and marker wells (as in the mod), and road sizes. Board figures crop the measured board
// renders (print/tts/art/*.png from the design canvas) and mark them from print/tts/art/layout.json.
import { execFileSync } from "node:child_process";
import { readFileSync, writeFileSync, rmSync, mkdirSync } from "node:fs";
import { resolve } from "node:path";
import { ROOT, ART, companies, GOODS_ART, ICONS, SITE, MARKER, ROAD } from "./lib.mjs";
import { K, fontFaces } from "./artkit.mjs";
import { artboard, shootBoard } from "./designkit.mjs";
import { wells } from "./gen-art-wells.mjs";

const CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome";
const OUT = resolve(ROOT, "rulebook/figures");
mkdirSync(OUT, { recursive: true });
const L = JSON.parse(readFileSync(resolve(ART, "layout.json"), "utf8"));
const S3 = Math.sqrt(3), TU = 1.6; // table units per hex edge, in the mod
const co = (id) => companies.find((c) => c.id === id);
const CSS = `${fontFaces()}*{box-sizing:border-box;margin:0}body{background:#fff}
  text{font-family:"Barlow Semi Condensed",sans-serif;font-weight:700}`;

function shoot(name, w, h, body, scale = 3) {
  const tmp = resolve(OUT, `_${name}.html`), out = resolve(OUT, `${name}.png`);
  writeFileSync(tmp, `<!doctype html><html><head><meta charset="utf-8"><style>${CSS}</style></head><body><div style="width:${w}px;height:${h}px;overflow:hidden">${body}</div></body></html>`);
  execFileSync(CHROME, ["--headless", "--disable-gpu", "--hide-scrollbars", `--force-device-scale-factor=${scale}`, "--virtual-time-budget=4000",
    "--allow-file-access-from-files", `--window-size=${w},${h}`, `--screenshot=${out}`, `file://${tmp}`], { stdio: "ignore" });
  rmSync(tmp);
  console.log(`wrote rulebook/figures/${name}.png`);
}

const fitFrame = (w, h, inner) => `<div style="width:${w}px;height:${h}px;background:#E8E3D6;display:flex;justify-content:center;align-items:center">
  <div id="fit" style="width:${w - 36}px;display:flex;flex-direction:column;gap:20px;align-items:center">${inner}</div></div>
  <script>addEventListener("load", () => { const f = document.getElementById("fit"); const s = Math.min(1, ${h - 36} / f.scrollHeight); f.style.zoom = s; f.style.width = (${w - 36} / s) + "px"; });</script>`;

// (headless Chrome's viewport is shorter than its window: clip in a div, never on the body, or the foot is lost)

// ---------------------------------------------------------------- island pieces (units: hex edges, +y up)
const hexCorner = (h, k) => [h[0] + Math.cos(((90 - 60 * k) * Math.PI) / 180), h[1] + Math.sin(((90 - 60 * k) * Math.PI) / 180)];
const hexPath = (h) => Array.from({ length: 6 }, (_, k) => hexCorner(h, k)).map(([x, y]) => `${x.toFixed(4)},${(-y).toFixed(4)}`).join(" ");
function hex(h, good) {
  const a = GOODS_ART[good];
  return `<polygon points="${hexPath(h)}" fill="${a.color}" stroke="${K.face}" stroke-width="0.04"/>
    <svg x="${h[0] - 0.22}" y="${-h[1] - 0.22}" width="0.44" height="0.44" viewBox="0 0 24 24" fill="${a.ink}" opacity="0.55">${ICONS[good]}</svg>
`;
}
const marker = (x, y, id) => { const c = co(id), r = MARKER / TU / 2;
  return `<circle cx="${x}" cy="${-y}" r="${r}" fill="${c.color}" stroke="${K.ink}" stroke-width="0.012"/>
    <svg x="${x - r * 0.62}" y="${-y - r * 0.78}" width="${r * 1.24}" height="${r * 1.24}" viewBox="0 0 24 24" fill="${c.ink}">${ICONS[c.symbol]}</svg>`; };
// a settlement: the wells' hull grown to the piece's diameter (as the mod and the print pieces draw it); markers in
// its wells in order, then open slots (dashed)
function settlement([x, y], kind, ids = [], { rot = 0 } = {}) {
  const d = SITE[kind] / TU, ws = wells[kind], r = (0.5 - Math.max(...ws.map(([u, v]) => Math.hypot(u, v)))) * d;
  const rt = (rot * Math.PI) / 180, at = ([u, v]) => [x + d * (u * Math.cos(rt) - -v * Math.sin(rt)), y + d * (u * Math.sin(rt) + -v * Math.cos(rt))];
  const pts = ws.map(at);
  const n = 96, ring = Array.from({ length: n }, (_, i) => {
    const a = (2 * Math.PI * i) / n, e = [Math.cos(a), Math.sin(a)];
    const p = pts.reduce((b, q) => (q[0] * e[0] + q[1] * e[1] > b[0] * e[0] + b[1] * e[1] ? q : b));
    return [p[0] + r * e[0], p[1] + r * e[1]];
  });
  const body = `<polygon points="${ring.map(([u, v]) => `${u.toFixed(4)},${(-v).toFixed(4)}`).join(" ")}" fill="#E9E2D0" stroke="${K.ink}" stroke-width="0.02"/>`;
  const slots = pts.map(([u, v], i) => (ids[i] ? marker(u, v, ids[i]) : `<circle cx="${u}" cy="${-v}" r="${MARKER / TU / 2}" fill="none" stroke="${K.quiet}" stroke-width="0.012" stroke-dasharray="0.03 0.025"/>`));
  return body + slots.join("");
}
function road(a, b) {
  const [mx, my] = [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2], deg = (Math.atan2(-(b[1] - a[1]), b[0] - a[0]) * 180) / Math.PI;
  const l = ROAD.len / TU, w = ROAD.wid / TU;
  return `<rect x="${mx - l / 2}" y="${-my - w / 2}" width="${l}" height="${w}" fill="#7A5A3A" stroke="${K.ink}" stroke-width="0.012" transform="rotate(${deg} ${mx} ${-my})"/>`;
}
function label([x, y], text, [dx, dy], from = 0) {   // from: how far out from the point the leader starts
  const tx = x + dx, ty = y + dy, w = 0.11 * text.length + 0.16, h = 0.3, len = Math.hypot(dx, dy) || 1;
  const sx = x + (dx / len) * from, sy = y + (dy / len) * from, ex = tx - (dx / len) * (h / 2), ey = ty - (dy / len) * (h / 2);
  return `<line x1="${sx}" y1="${-sy}" x2="${ex}" y2="${-ey}" stroke="${K.face}" stroke-width="0.02"/>
    <rect x="${tx - w / 2}" y="${-ty - h / 2}" width="${w}" height="${h}" rx="0.06" fill="${K.face}" stroke="${K.ink}" stroke-width="0.012"/>
    <text x="${tx}" y="${-ty + 0.07}" font-size="0.19" text-anchor="middle" fill="${K.ink}">${text}</text>`;
}
function island(name, box, inner, px = 160) {
  const [x0, y0, x1, y1] = box, w = Math.round((x1 - x0) * px), h = Math.round((y1 - y0) * px);
  shoot(name, w, h, `<svg width="${w}" height="${h}" viewBox="${x0} ${-y1} ${x1 - x0} ${y1 - y0}" xmlns="http://www.w3.org/2000/svg">
    <rect x="${x0}" y="${-y1}" width="${x1 - x0}" height="${y1 - y0}" fill="#2D5F7E"/>${inner}</svg>`);
}

// ---------------------------------------------------------------- figures
const FIG = {};

// 2.4.9: a village, a town, and a city on the island, with roads between them
FIG.settlements = () => {
  const row2 = [-2, -1, 0, 1, 2].map((i) => [i * S3, 0]), row1 = [-1.5, -0.5, 0.5, 1.5].map((i) => [i * S3, 1.5]);
  const goodsOf = ["bread", "lumber", "meat", "iron", "brick"], up = ["brick", "iron", "lumber", "bread"];
  const V = [-S3, 1], A = [-S3 / 2, 0.5], T = [0, 1], B = [S3 / 2, 0.5], C = [S3, 1];
  island("settlements", [-2.4, -0.25, 2.4, 2.35],
    row2.map((h, i) => hex(h, goodsOf[i])).join("") + row1.map((h, i) => hex(h, up[i])).join("") +
    road(V, A) + road(A, T) + road(T, B) + road(B, C) +
    settlement(V, "village", ["TW"]) + settlement(T, "town", ["HH"]) + settlement(C, "city", ["CC", "FH"]) +
    label(V, "Village", [0, 0.75], SITE.village / TU / 2) + label(T, "Town", [0, 0.75], 0.13) + label(C, "City", [0, 0.75], SITE.city / TU / 2) +
    label([T[0] + 0.23 * SITE.town / TU, T[1]], "Open slot", [0.7, -0.9], MARKER / TU / 2));
};

// 4.3.11: the stock market's corners, cropped from the board, with the moves at the edges
function stockCrop(name, [x0, y0, x1, y1], marks, side = "", below = false) {
  const W = L.stock.w, H = L.stock.h, w = x1 - x0, h = y1 - y0, px = 2;
  const at = (row, col) => { const c = L.stock.cells.find((q) => q.row === row && q.col === col); return [c.fx * W - x0 + 15, (c.fy - 0.0065) * H - y0 + 9]; };
  const tok = (p, id, dx = 0) => { const c = co(id), [x, y] = [p[0] + dx, p[1]];
    return `<circle cx="${x}" cy="${y}" r="11" fill="${c.color}" stroke="${K.ink}" stroke-width="1.3"/><svg x="${x - 7}" y="${y - 7}" width="14" height="14" viewBox="0 0 24 24" fill="${c.ink}">${ICONS[c.symbol]}</svg>`; };
  const arrow = (a, b, bend = 0) => { const mx = (a[0] + b[0]) / 2 + bend, my = (a[1] + b[1]) / 2 - Math.abs(bend);
    return `<path d="M${a[0]},${a[1]} Q${mx},${my} ${b[0]},${b[1]}" fill="none" stroke="#C0392B" stroke-width="3" marker-end="url(#ah)"/>`; };
  const svg = marks({ at, tok, arrow });
  const sideW = side && !below ? 230 : 0, sideH = side && below ? 150 : 0;
  shoot(name, w * px + sideW, h * px + sideH, `<div style="display:flex;flex-direction:${below ? "column" : "row"};align-items:${below ? "flex-start" : "center"};gap:${below ? 12 : 0}px"><div style="position:relative;width:${w * px}px;height:${h * px}px;overflow:hidden;flex:none">
    <img src="file://${ART}/stock.png" style="position:absolute;left:${-x0 * px}px;top:${-y0 * px}px;width:${W * px}px;height:${H * px}px">
    <svg style="position:absolute;left:0;top:0" width="${w * px}" height="${h * px}" viewBox="0 0 ${w} ${h}">
      <defs><marker id="ah" markerUnits="userSpaceOnUse" markerWidth="10" markerHeight="10" refX="8" refY="5" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="#C0392B"/></marker></defs>${svg}</svg></div>${side ? `<div style="${below ? `width:${w * px}px` : `width:${sideW}px;padding:0 0 0 18px`}">${side}</div>` : ""}</div>`);
}
FIG["stock-corners"] = () => {
  // lower left: a move left at the end of row 7 turns down to row 8; a move left from row 8's first space enters B
  stockCrop("stock-lower-left", [14, 300, 220, 480], ({ at, tok, arrow }) =>
    tok(at(6, 0), "TW") + arrow([at(6, 0)[0] - 4, at(6, 0)[1] + 14], [at(7, 0)[0] - 4, at(7, 0)[1] - 16], -14) +
    tok(at(8, 0), "SV") + arrow([at(8, 0)[0] - 15, at(8, 0)[1]], [at(8, -1)[0] - 2, at(8, -1)[1]], 0));
  // upper right: a move right at the end of row 5 turns up to row 4; $450 stays put
  stockCrop("stock-upper-right", [560, 14, 960, 270], ({ at, tok, arrow }) =>
    tok(at(4, 11), "CC") + arrow([at(4, 11)[0] + 6, at(4, 11)[1] - 14], [at(3, 11)[0] + 6, at(3, 11)[1] + 14], 18) +
    tok(at(0, 14), "FH"));
};

// poker chips: money is not in the box; figures show it as plain chips, one color a value
export const CHIPS = { 1: ["#F4F1E8", K.ink], 5: ["#B3261E", "#FFFFFF"], 10: ["#1F5FA8", "#FFFFFF"], 20: ["#F2C230", K.ink], 100: ["#26262B", "#FFFFFF"], 500: ["#7B3FA0", "#FFFFFF"] };
function chip(x, y, v, r = 22) {
  const [fill, ink] = CHIPS[v];
  const notches = Array.from({ length: 8 }, (_, k) =>
    `<rect x="${x - r * 0.12}" y="${y - r}" width="${r * 0.24}" height="${r * 0.22}" fill="${ink}" opacity="0.85" transform="rotate(${k * 45} ${x} ${y})"/>`).join("");
  return `<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}" stroke="${K.ink}" stroke-width="1.2"/>${notches}
    <circle cx="${x}" cy="${y}" r="${r * 0.66}" fill="none" stroke="${ink}" stroke-width="1" opacity="0.7"/>
    <text x="${x}" y="${y + r * 0.22}" font-size="${r * (v >= 100 ? 0.48 : 0.62)}" text-anchor="middle" fill="${ink}">$${v}</text>`;
}
// a stack of chips seen a little from the side: the top chip shows its value
export const chipStack = (x, y, v, n, r = 22) => Array.from({ length: n }, (_, k) => chip(x, y - k * r * 0.18, v, r)).join("");
FIG.chips = () => {
  const vs = Object.keys(CHIPS).map(Number), w = vs.length * 64 + 16;
  shoot("chips", w, 80, `<svg width="${w}" height="80" viewBox="0 0 ${w} 80">${vs.map((v, i) => chip(40 + i * 64, 40, v)).join("")}</svg>`);
};


// ---------------------------------------------------------------- more pieces: the whole island, cubes, cards, arrows
const ISLAND = (() => { const out = []; [3, 4, 5, 4, 3].forEach((w, r) => { for (let i = 0; i < w; i++) out.push([(i - (w - 1) / 2) * S3, (2 - r) * 1.5]); }); return out; })();
// a fixed deal for the figures: 4 lumber, 4 bread, 5 meat, 3 brick, 3 iron
const DEAL = ["lumber", "meat", "bread", "iron", "brick", "meat", "lumber", "bread", "meat", "iron", "lumber", "bread", "brick", "meat", "iron", "lumber", "meat", "bread", "brick"];
// the sea frame: the island's outline grown by the frame's width (16 of 38 mm), as one rounded band
function seaFrame() {
  const pts = ISLAND.flatMap((h) => Array.from({ length: 6 }, (_, k) => hexCorner(h, k)));
  const hull = (() => { const p = [...pts].sort((a, b) => a[0] - b[0] || a[1] - b[1]), cr = (o, a, b) => (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0]);
    const half = (l) => { const h = []; for (const q of l) { while (h.length >= 2 && cr(h.at(-2), h.at(-1), q) <= 0) h.pop(); h.push(q); } h.pop(); return h; };
    return [...half(p), ...half([...p].reverse())]; })();
  const d = hull.map(([x, y]) => `${x.toFixed(3)},${(-y).toFixed(3)}`).join(" ");
  return `<polygon points="${d}" fill="#2D5F7E" stroke="#2D5F7E" stroke-width="${2 * 16 / 38}" stroke-linejoin="round"/>`;
}
const wholeIsland = (hexOverlay = "") => seaFrame() + ISLAND.map((h, i) => hex(h, DEAL[i])).join("") + hexOverlay;
function islandSvg(box, inner, wpx, bg = "none") {
  const [x0, y0, x1, y1] = box, h = (wpx * (y1 - y0)) / (x1 - x0);
  return `<svg width="${wpx}" height="${h}" viewBox="${x0} ${-y1} ${x1 - x0} ${y1 - y0}" xmlns="http://www.w3.org/2000/svg"><rect x="${x0}" y="${-y1}" width="${x1 - x0}" height="${y1 - y0}" fill="${bg}"/>${inner}</svg>`;
}
// a goods cube in island units, or in pixels for HTML figures
const cube = (x, y, g, s = 0.12) => `<rect x="${x - s / 2}" y="${-y - s / 2}" width="${s}" height="${s}" rx="${s * 0.12}" fill="${GOODS_ART[g].color}" stroke="${K.ink}" stroke-width="${s * 0.08}"/>`;
const cubePx = (g, s = 16) => `<span style="display:inline-block;width:${s}px;height:${s}px;border-radius:2px;background:${GOODS_ART[g].color};border:1px solid ${K.ink};margin:1px"></span>`;
// a card cut from the mod's card sheets (cols x rows of 660 x 440)
function cardImg(sheet, index, w, rot = 0) {
  const sh = L.sheets[sheet], h = (w * 440) / 660, c = index % sh.cols, r = Math.floor(index / sh.cols);
  return `<div style="width:${w}px;height:${h}px;border-radius:${w * 0.04}px;box-shadow:0 1px 3px #0005;transform:rotate(${rot}deg);background:url(file://${ART}/${sh.name}.png) ${-c * w}px ${-r * h}px / ${sh.cols * w}px ${sh.rows * h}px"></div>`;
}
const arrowDefs = `<defs><marker id="ah" markerUnits="userSpaceOnUse" markerWidth="10" markerHeight="10" refX="8" refY="5" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="#C0392B"/></marker>
  <marker id="ahi" markerUnits="userSpaceOnUse" markerWidth="0.12" markerHeight="0.12" refX="0.1" refY="0.06" orient="auto"><path d="M0,0 L0.12,0.06 L0,0.12 z" fill="#C0392B"/></marker></defs>`;
const arrowI = (a, b, bend = 0) => { const mx = (a[0] + b[0]) / 2 + bend, my = (a[1] + b[1]) / 2 + bend * 0.3;
  return `<path d="M${a[0]},${-a[1]} Q${mx},${-my} ${b[0]},${-b[1]}" fill="none" stroke="#C0392B" stroke-width="0.035" marker-end="url(#ahi)"/>`; };
const num = ([x, y], n) => `<circle cx="${x}" cy="${-y}" r="0.11" fill="${K.face}" stroke="#C0392B" stroke-width="0.025"/><text x="${x}" y="${-y + 0.06}" font-size="0.15" text-anchor="middle" fill="#C0392B">${n}</text>`;
const tag = ([x, y], text, size = 0.17) => { const w = size * 0.56 * text.length + 0.14, h = size * 1.6;
  return `<rect x="${x - w / 2}" y="${-y - h / 2}" width="${w}" height="${h}" rx="0.05" fill="${K.face}" stroke="${K.ink}" stroke-width="0.012"/><text x="${x}" y="${-y + size * 0.36}" font-size="${size}" text-anchor="middle" fill="${K.ink}">${text}</text>`; };
const panelTitle = (text) => `<div style="font:700 15px 'Barlow Semi Condensed';color:${K.ink};margin:0 0 6px">${text}</div>`;

// 2.3.8: hex, corner, edge, and coast corners on the island's top-left
FIG["hex-terms"] = () => {
  const box = [-4.9, 0.6, 1.4, 4.6];
  const t0 = ISLAND[0], t1 = ISLAND[1], r1a = ISLAND[3];                        // top row, first two; second row, first
  const inner3 = hexCorner(t0, 3), edgeMid = [(hexCorner(t0, 2)[0] + hexCorner(t0, 3)[0]) / 2, (hexCorner(t0, 2)[1] + hexCorner(t0, 3)[1]) / 2];
  const coast2 = hexCorner(t0, 4), coast1 = hexCorner(t0, 5);
  const dot = ([x, y]) => `<circle cx="${x}" cy="${-y}" r="0.07" fill="${K.face}" stroke="${K.ink}" stroke-width="0.025"/>`;
  const inner = wholeIsland() +
    `<polyline points="${[hexCorner(t0, 2), hexCorner(t0, 3)].map(([x, y]) => `${x},${-y}`).join(" ")}" stroke="${K.face}" stroke-width="0.09" stroke-linecap="round"/>` +
    dot(inner3) + dot(coast2) + dot(coast1) +
    label(t0, "Hex", [0.0, 0.0001]).replace(/<line[^>]*>/, "") +
    label(inner3, "Corner", [0.85, -0.45], 0.07) + label(edgeMid, "Edge", [0.75, 0.42], 0.05) +
    label(coast2, "Coast corner, 2 hexes", [-1.35, -0.55], 0.07) + label(coast1, "Coast corner, 1 hex", [-1.35, 0.55], 0.07);
  shoot("hex-terms", 620, Math.round((620 * (box[3] - box[1])) / (box[2] - box[0])), islandSvg(box, inner, 620, "#E8E3D6"));
  void t1; void r1a;
};

// 8.3.5: a network with a blocking settlement, before and after B is upgraded
FIG.network = () => {
  const c = [[-2 * S3, 1], [-1.5 * S3, 0.5], [-S3, 1], [-0.5 * S3, 0.5], [0, 1], [0.5 * S3, 0.5]];
  const box = [-4.1, -0.4, 1.7, 2.3];
  const glow = (a, b) => `<line x1="${a[0]}" y1="${-a[1]}" x2="${b[0]}" y2="${-b[1]}" stroke="#F2D14A" stroke-width="0.26" stroke-linecap="round" opacity="0.75"/>`;
  const ring = ([x, y]) => `<circle cx="${x}" cy="${-y}" r="0.3" fill="#F2D14A" opacity="0.75"/>`;
  const panel = (upgraded) => {
    const reach = upgraded ? 5 : 2;
    let s = wholeIsland();
    for (let k = 0; k < reach; k++) s += glow(c[k], c[k + 1]);
    for (let k = 0; k <= reach; k++) s += ring(c[k]);
    for (let k = 0; k < 5; k++) s += road(c[k], c[k + 1]);
    s += settlement(c[0], "village", ["TW"]) + (upgraded ? settlement(c[2], "town", ["CC"]) : settlement(c[2], "village", ["CC"])) + settlement(c[4], "town", ["HH"]);
    s += ["A", "", "B", "", "C", "D"].map((t, k) => (t ? tag([c[k][0], c[k][1] - 0.5], t, 0.16) : "")).join("");
    s += upgraded ? label([c[2][0] + 0.23 * SITE.town / TU, c[2][1]], "Open slot", [0.35, 0.72], MARKER / TU / 2)
                  : label(c[2], "Blocking settlement", [0.2, 0.72], SITE.village / TU / 2);
    return islandSvg(box, s, 520, "#E8E3D6");
  };
  shoot("network", 520, 640, `<div style="display:flex;flex-direction:column;gap:18px">
    <div>${panelTitle("B is full and holds no TW marker: TW's network ends at B")}${panel(false)}</div>
    <div>${panelTitle("B upgraded, with an open slot: TW's network runs on to C and D")}${panel(true)}</div></div>`);
};

// 9.3.4: the harvest example
FIG.harvest = () => {
  const A = [-S3, 1], B = [0.5 * S3, 0.5], mid1 = [-0.5 * S3, 0.5], mid2 = [0, 1];
  const goodsAt = new Map([["-1.73,0", "bread"], ["-2.6,1.5", "lumber"], ["-0.87,1.5", "iron"], ["0,0", "meat"], ["1.73,0", "meat"], ["0.87,1.5", "brick"]]);
  const key = ([x, y]) => `${(Math.round(x * 100) / 100).toString()},${y}`;
  const deal = ISLAND.map((h, i) => goodsAt.get(key(h)) ?? DEAL[i]);
  const H = (g, near) => ISLAND.find((h) => goodsAt.get(key(h)) === g && (!near || Math.hypot(h[0] - near[0], h[1] - near[1]) < 1.05));
  let s = seaFrame() + ISLAND.map((h, i) => hex(h, deal[i])).join("");
  s += road(A, mid1) + road(mid1, mid2) + road(mid2, B) + settlement(A, "city", ["FH"]) + settlement(B, "town", ["FH"]);
  const iron = H("iron", A), lumber = H("lumber", A), meat1 = ISLAND.find((h) => key(h) === "0,0"), meat2 = ISLAND.find((h) => key(h) === "1.73,0");
  const toward = (h, p, f = 0.62) => [h[0] + (p[0] - h[0]) * f, h[1] + (p[1] - h[1]) * f];
  s += arrowI([iron[0], iron[1] - 0.15], toward(iron, A, 0.72)) + num([iron[0] - 0.25, iron[1] - 0.3], 1);
  s += arrowI([meat1[0], meat1[1] + 0.15], toward(meat1, B, 0.72)) + num([meat1[0] + 0.25, meat1[1] + 0.1], 2);
  s += arrowI([lumber[0] + 0.1, lumber[1] - 0.15], toward(lumber, A, 0.75)) + num([lumber[0] + 0.35, lumber[1] - 0.25], 3);
  s += arrowI([meat2[0] - 0.1, meat2[1] + 0.15], toward(meat2, B, 0.75)) + num([meat2[0] - 0.4, meat2[1] + 0.25], 4);
  const bonus = ([x, y], text, g, n) => { const w = 0.15 * 0.56 * text.length + 0.14 + n * 0.19;
    return `<rect x="${x - w / 2}" y="${-y - 0.12}" width="${w}" height="0.24" rx="0.05" fill="${K.face}" stroke="${K.ink}" stroke-width="0.012"/>` +
      `<text x="${x - w / 2 + 0.08}" y="${-y + 0.055}" font-size="0.15" fill="${K.ink}">${text}</text>` +
      Array.from({ length: n }, (_, k) => cube(x + w / 2 - 0.13 - k * 0.19, y, g, 0.14)).join(""); };
  s += bonus([A[0] - 0.2, A[1] + 0.95], "City bonus: 2 Iron", "iron", 2) + bonus([B[0] + 0.3, B[1] - 0.95], "Town bonus: 1 Meat", "meat", 1);
  s += tag([A[0] - 0.12, A[1] - 0.42], "A", 0.16) + tag([B[0] + 0.42, B[1] + 0.12], "B", 0.16);
  const box = [-3.2, -0.9, 2.3, 2.6];
  // the arrows' order, in the circles the figure uses, so a step number never reads as a count
  const step = (n) => `<span style="display:inline-flex;width:18px;height:18px;border-radius:50%;border:2px solid #C0392B;color:#C0392B;font:700 12px 'Barlow Semi Condensed';align-items:center;justify-content:center;vertical-align:middle;margin-right:3px">${n}</span>`;
  const row = (cells) => `<div style="display:flex;gap:14px;flex-wrap:wrap;align-items:center">${cells.join("")}</div>`;
  const cell = (inner) => `<span style="display:inline-flex;align-items:center;gap:3px">${inner}</span>`;
  const total = `<div style="font:600 15px 'Barlow Semi Condensed';color:${K.ink};margin-top:8px;display:flex;flex-direction:column;gap:6px">
    ${row([cell(`${step(1)} visit at A: ${cubePx("iron", 14)} <span style="font-weight:500;color:#6B655C">· could have been Bread or Lumber</span>`), cell(`${step(2)} visit at B: ${cubePx("meat", 14)}`)])}
    ${row([cell(`${step(3)} extra at A: ${cubePx("lumber", 14)} <span style="font-weight:500;color:#6B655C">· a hex not yet worked from A, so Lumber or Bread</span>`)])}
    ${row([cell(`${step(4)} extra at B: ${cubePx("meat", 14)} <span style="font-weight:500;color:#6B655C">· a hex not yet worked from B, so Brick or the other Meat</span>`)])}
    ${row([cell(`City bonus: ${cubePx("iron", 14)}${cubePx("iron", 14)} <span style="font-weight:500;color:#6B655C">· must be Iron or Lumber, the goods taken at A</span>`)])}
    ${row([cell(`Town bonus: ${cubePx("meat", 14)} <span style="font-weight:500;color:#6B655C">· must be Meat, the only good taken at B</span>`)])}
    <div><b>In all, 7 goods:</b> 1 Lumber ${cubePx("lumber", 14)}, 3 Meat ${cubePx("meat", 14)}${cubePx("meat", 14)}${cubePx("meat", 14)}, 3 Iron ${cubePx("iron", 14)}${cubePx("iron", 14)}${cubePx("iron", 14)}</div></div>`;
  shoot("harvest", 640, 590, `${islandSvg(box, arrowDefs + s, 640, "#E8E3D6")}${total}`);
};

// 16.1.14: the bandit on a Meat hex
FIG.bandit = () => {
  const mh = ISLAND[9], V = hexCorner(mh, 0), T = hexCorner(mh, 2);   // a meat hex in the middle row
  let s = wholeIsland();
  s += `<polygon points="${hexPath(mh)}" fill="#1E2226" opacity="0.28"/>`;
  s += `<g transform="translate(${mh[0]} ${-mh[1] + 0.05})"><ellipse cx="0" cy="0.28" rx="0.26" ry="0.07" fill="#000" opacity="0.35"/>
    <path d="M-0.2,0.28 L-0.13,0.02 Q-0.18,-0.12 -0.07,-0.2 A0.13,0.13 0 1 1 0.07,-0.2 Q0.18,-0.12 0.13,0.02 L0.2,0.28 Z" fill="#1E2226" stroke="${K.face}" stroke-width="0.02"/></g>`;
  s += settlement(V, "village", ["TW"]) + settlement(T, "town", ["CC", "HH"]);
  s += tag([mh[0] - 0.05, mh[1] - 0.5], "Produces nothing", 0.13);
  const box = [-2.2, -1.2, 2.6, 2.0];
  const chart = (id, goods) => `<div style="display:flex;align-items:center;gap:6px;font:700 14px 'Barlow Semi Condensed'"><span style="display:inline-block;width:14px;height:14px;border-radius:50%;background:${co(id).color};border:1px solid ${K.ink}"></span>${id}: ${goods.length ? goods.map((g) => cubePx(g, 14)).join("") : "<span style='font-weight:500;color:#5A5850'>no goods</span>"}</div>`;
  shoot("bandit", 560, 480, `<div style="display:flex;flex-direction:column;gap:10px">${islandSvg(box, s, 560, "#E8E3D6")}
    <div style="display:flex;gap:22px;align-items:center;font-size:20px;zoom:1.3">${chart("TW", ["brick", "brick"])}${chart("CC", ["meat"])}${chart("HH", [])}</div>
    <div style="font:600 22px 'Barlow Semi Condensed'">The winner takes 1 Brick from TW <span style="color:#C0392B">→</span> and gives it to AS.</div></div>`);
};

// 4.4.6: a price cap: FH's move right stops short of $140; a company with 2 towns goes on to $155
FIG["price-cap"] = () => {
  const X = (p) => `<path d="M${p[0] - 10},${p[1] - 10} L${p[0] + 10},${p[1] + 10} M${p[0] + 10},${p[1] - 10} L${p[0] - 10},${p[1] + 10}" stroke="#C0392B" stroke-width="4" stroke-linecap="round"/>`;
  const crop = [235, 117, 590, 177];
  stockCrop("price-cap-stopped", crop, ({ at, tok }) => tok(at(2, 5), "FH") + X(at(2, 6)));
  stockCrop("price-cap-moves", crop, ({ at, tok, arrow }) =>
    `<circle cx="${at(2, 5)[0]}" cy="${at(2, 5)[1]}" r="11" fill="none" stroke="${co("SV").color}" stroke-width="2" stroke-dasharray="4 3"/>` +
    arrow([at(2, 5)[0] + 4, at(2, 5)[1] - 14], [at(2, 6)[0] - 4, at(2, 6)[1] - 14], 10) + arrow([at(2, 6)[0] + 4, at(2, 6)[1] - 14], [at(2, 7)[0] - 4, at(2, 7)[1] - 14], 10) +
    tok(at(2, 7), "SV"));
};

// 5.3.8: a share sale: CC sells 3 from $90, paid at $90, and falls 3 spaces
FIG["share-sale"] = () => {
  const cc = co("CC");
  const card = `<div style="display:inline-flex;width:54px;height:36px;border:1px solid ${K.ink};border-radius:3px;background:${K.face};overflow:hidden;margin:0 4px 0 0;vertical-align:middle">
    <div style="width:13px;background:${cc.color}"></div><div style="flex:1;display:flex;align-items:center;justify-content:center;font:700 13px 'Barlow Semi Condensed'">10%</div></div>`;
  const side = `<div style="font:700 18px 'Barlow Semi Condensed';color:${K.ink};line-height:1.35">A player sells 3 CC shares<br>Paid 3 × $90 = $270</div>
    <div style="margin:12px 0 6px">${card}${card}${card}</div><div style="font:600 15px 'Barlow Semi Condensed';color:${K.quiet}">go to the Bank pool, and CC's price falls 1 space for each</div>`;
  stockCrop("share-sale", [150, 150, 340, 380], ({ at, tok, arrow }) => {
    const a = at(3, 3);
    return `<circle cx="${a[0]}" cy="${a[1]}" r="11" fill="none" stroke="${cc.color}" stroke-width="2" stroke-dasharray="4 3"/>` +
      arrow([a[0] + 14, a[1] + 8], [at(4, 3)[0] + 14, at(4, 3)[1] - 8], 8) + arrow([at(4, 3)[0] + 14, at(4, 3)[1] + 8], [at(5, 3)[0] + 14, at(5, 3)[1] - 8], 8) +
      arrow([at(5, 3)[0] + 14, at(5, 3)[1] + 8], [at(6, 3)[0] + 14, at(6, 3)[1] - 8], 8) + tok(at(6, 3), "CC");
  }, side, true);
};

// 12.1.6: the resource market at the end of an OR in green (the example in chapter 12)
FIG["market-end"] = () => {
  const W = L.goods.w, H = L.goods.h, x0 = 18, y0 = 66, x1 = 662, y1 = 722, px = 1.6;
  const col = (id) => L.goods.cols.find((c) => c.id === id);
  const stepAt = (id, price) => { const s = col(id).steps.find((q) => q.price === price); return [s.fx * W - x0 + 26, s.fy * H - y0]; };
  const bin = (id) => { const b = col(id).stock; return [b.fx * W - x0, b.fy * H - y0]; };
  const before = { brick: 25, lumber: 15, meat: 10, bread: 40, iron: 20 }, after = { brick: 35, lumber: 10, meat: 10, bread: 40, iron: 25 };
  const stock = { brick: [0, 0], lumber: [20, 4], meat: [12, 6], bread: [0, 0], iron: [4, 3] };
  let s = "";
  for (const g of Object.keys(before)) {
    const a = stepAt(g, before[g]), b = stepAt(g, after[g]), c = GOODS_ART[g].color;
    if (before[g] !== after[g]) s += `<path d="M${a[0] + 12},${a[1]} C${a[0] + 34},${a[1]} ${b[0] + 34},${b[1]} ${b[0] + 12},${b[1]}" fill="none" stroke="#C0392B" stroke-width="2.5" marker-end="url(#ah)"/>`;
    s += `<rect x="${a[0] - 9}" y="${a[1] - 9}" width="18" height="18" rx="2" fill="${c}" stroke="${K.ink}" stroke-width="1.3"/>`;
    if (before[g] !== after[g]) s += `<rect x="${b[0] - 9}" y="${b[1] - 9}" width="18" height="18" rx="2" fill="none" stroke="${c}" stroke-width="2.6" stroke-dasharray="4 2"/>`;
    const [n, out] = stock[g], p = bin(g);
    s += `<text x="${p[0]}" y="${p[1] - 18}" font-size="15" text-anchor="middle" fill="${K.ink}">${n} in stock</text>` +
      `<text x="${p[0]}" y="${p[1] + 2}" font-size="15" text-anchor="middle" fill="#C0392B">${out ? `exports ${out}` : "exports none"}</text>` +
      `<text x="${p[0]}" y="${p[1] + 22}" font-size="15" text-anchor="middle" fill="${K.ink}">${n - out} left</text>`;
  }
  const w = (x1 - x0) * px, h = (y1 - y0) * px;
  shoot("market-end", Math.round(w), Math.round(h), `<div style="position:relative;width:${w}px;height:${h}px;overflow:hidden">
    <img src="file://${ART}/goods.png" style="position:absolute;left:${-x0 * px}px;top:${-y0 * px}px;width:${W * px}px;height:${H * px}px">
    <svg style="position:absolute;left:0;top:0" width="${w}" height="${h}" viewBox="0 0 ${x1 - x0} ${y1 - y0}">${arrowDefs}${s}</svg></div>`);
};

// 2.1.5: the components, laid out and named as in rule 2.1.1
FIG.components = () => {
  const lab = (t) => `<div style="font:700 15px 'Barlow Semi Condensed';color:${K.ink};text-align:center;margin-top:5px;line-height:1.15">${t}</div>`;
  const item = (html, t) => `<div style="display:flex;flex-direction:column;align-items:center">${html}${lab(t)}</div>`;
  const svgOf = (inner, w, box) => islandSvg(box, inner, w);
  const pawn = `<svg width="34" height="44" viewBox="-0.25 -0.3 0.5 0.62"><path d="M-0.2,0.28 L-0.13,0.02 Q-0.18,-0.12 -0.07,-0.2 A0.13,0.13 0 1 1 0.07,-0.2 Q0.18,-0.12 0.13,0.02 L0.2,0.28 Z" fill="#1E2226"/></svg>`;
  const disc = (inner, bg = "#fff") => `<div style="width:38px;height:38px;border-radius:50%;background:${bg};border:1.5px solid ${K.ink};display:flex;flex-direction:column;align-items:center;justify-content:center;font:700 10px 'Barlow Semi Condensed';line-height:1">${inner}</div>`;
  const board = (f, w) => `<img src="file://${ART}/${f}.png" style="width:${w}px;box-shadow:0 1px 4px #0006">`;
  const fan = (sheet, idx, w, step) => `<div style="display:flex">${idx.map((x, k) => `<div style="margin-left:${k ? -step : 0}px">${cardImg(sheet, x, w)}</div>`).join("")}</div>`;
  const row1 = `<div style="display:flex;gap:22px;align-items:flex-end;justify-content:center">
    ${item(board("stock", 560), "Stock market")}${item(board("shares", 250), "Shares board: IPO, Bank pool, round track")}</div>`;
  const row2 = `<div style="display:flex;gap:22px;align-items:flex-end;justify-content:center">
    ${item(board("goods", 470), "Resource market")}${item(board("charter-HH", 340), "Charters (8)")}</div>`;
  const row3 = `<div style="display:flex;gap:22px;align-items:center;justify-content:center">
    ${item(islandSvg([-5.2, -4.6, 5.2, 4.6], wholeIsland(), 330), "19 terrain hexes in the sea frame")}
    <div style="display:flex;flex-direction:column;gap:14px;align-items:center">
      ${item(`<div style="display:flex;gap:6px">${cardImg("certs", 4, 110)}${cardImg("certs", 5, 110)}</div>`, "Share certificates: president's (20%) and 10%")}
      ${item(fan("harvesters", [0, 1, 2, 3, 4, 5, 6], 120, 92), "Harvester cards")}
      ${item(fan("privates", [0, 1, 2, 3, 4, 5, 6], 116, 86), "Privates (7)")}</div>
    ${item(`<img src="file://${OUT}/_aid.png" style="width:150px;box-shadow:0 1px 4px #0006">`, "Player aids (5)")}</div>`;
  const row4 = `<div style="display:grid;grid-template-columns:repeat(6,1fr);gap:16px 10px;align-items:end;justify-items:center">
    ${item(svgOf(settlement([0, 0], "village", []), 48, [-0.2, -0.2, 0.2, 0.2]), "Villages")}
    ${item(svgOf(settlement([0, 0], "town", []), 66, [-0.28, -0.2, 0.28, 0.2]), "Towns")}
    ${item(svgOf(settlement([0, 0], "city", []), 66, [-0.28, -0.25, 0.28, 0.25]), "Cities")}
    ${item(svgOf(road([-0.5, 0], [0.5, 0]), 72, [-0.3, -0.1, 0.3, 0.1]), "Roads")}
    ${item(`<div>${["brick", "lumber", "meat", "bread", "iron"].map((g) => cubePx(g, 16)).join("")}<br>${["brick", "lumber", "meat", "bread", "iron"].map((g) => cubePx(g, 26)).join("")}</div>`, "Goods cubes: small 1, large 5")}
    ${item(`<div style="display:flex;gap:3px">${["TW", "CC", "HH", "FH"].map((id) => svgOf(marker(0, 0, id), 32, [-0.12, -0.12, 0.12, 0.12])).join("")}</div>`, "Company markers")}
    ${item(svgOf(marker(0, 0, "SV").replace(/r="[\d.]+"/, 'r="0.115"'), 44, [-0.13, -0.13, 0.13, 0.13]), "Share price token")}
    ${item(disc(`PAR<span style="font-size:14px">80</span>`), "Par discs")}
    ${item(disc("SR"), "Round marker")}
    ${item(disc("P", "#26262B").replace("color", "x").replace(`font:700 10px`, `color:#fff;font:700 14px`), "Priority marker")}
    ${item(pawn, "Bandit (variant)")}
    ${item(`<svg width="150" height="44" viewBox="0 0 150 44">${chipStack(20, 30, 100, 3, 14)}${chipStack(56, 30, 20, 2, 14)}${chipStack(92, 30, 10, 2, 14)}${chipStack(128, 30, 1, 1, 14)}</svg>`, "Poker chips (not included)")}</div>`;
  shootBoard(artboard("PlayerAidFront"), resolve(OUT, "_aid.png"), 1);
  shoot("components", 900, 1000, fitFrame(900, 1000, row1 + row2 + row3 + row4), 2);
  rmSync(resolve(OUT, "_aid.png"));
};

// 2.7.3: the table after setup for 4 players
FIG.setup = () => {
  const lab = (t) => `<div style="font:700 14px 'Barlow Semi Condensed';color:${K.ink};text-align:center;margin-top:4px">${t}</div>`;
  const harvStack = `<div style="position:relative;width:96px;height:72px">${[0, 1, 2, 3].map((k) => `<div style="position:absolute;left:${k * 2}px;top:${k * 2}px">${cardImg("harvesters", 0, 90)}</div>`).join("")}</div>`;
  const privs = `<div style="display:flex;gap:3px">${[0, 1, 2, 3, 4, 5, 6].map((i) => cardImg("privates", i, 66)).join("")}</div>`;
  const cash = (who) => `<div style="display:flex;flex-direction:column;align-items:center"><svg width="150" height="62" viewBox="0 0 150 62">
      ${chipStack(22, 46, 100, 5, 16)}${chipStack(60, 46, 20, 4, 16)}${chipStack(98, 46, 10, 1, 16)}${chipStack(132, 46, 5, 2, 16)}</svg>
      <div style="font:700 13px 'Barlow Semi Condensed'">${who}: $600</div></div>`;
  shoot("setup", 900, 1180, fitFrame(900, 1180, `
    <div style="display:flex;gap:18px;align-items:flex-start">
      <div>${`<img src="file://${ART}/shares.png" style="width:250px;box-shadow:0 1px 3px #0005">`}${lab("Shares board: certificates in the IPO, round marker on SR")}</div>
      <div style="display:flex;flex-direction:column;gap:12px">
        <div>${`<img src="file://${ART}/stock.png" style="width:560px;box-shadow:0 1px 3px #0005">`}${lab("Stock market: no tokens yet")}</div>
        <div>${`<img src="file://${ART}/goods.png" style="width:560px;box-shadow:0 1px 3px #0005">`}${lab("Resource market: price cubes on their starting spaces, starting stock in the bins")}</div></div></div>
    <div style="display:flex;gap:26px;align-items:center">${islandSvg([-5.2, -4.6, 5.2, 4.6], wholeIsland(), 330)}
      <div style="display:flex;flex-direction:column;gap:16px;align-items:center"><div>${harvStack}${lab("Harvester stack, phase 1 on top")}</div>
        <div>${privs}${lab("Privates, P0 to P6")}</div></div></div>
    <div style="display:flex;justify-content:space-around;width:100%;margin-top:10px">${["Player 1", "Player 2", "Player 3", "Player 4"].map(cash).join("")}</div>
  `), 2);
};

const want = process.argv.slice(2);
for (const [k, f] of Object.entries(FIG)) if (!want.length || want.includes(k)) f();
