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
function stockCrop(name, [x0, y0, x1, y1], marks) {
  const W = L.stock.w, H = L.stock.h, w = x1 - x0, h = y1 - y0, px = 2;
  const at = (row, col) => { const c = L.stock.cells.find((q) => q.row === row && q.col === col); return [c.fx * W - x0 + 12, (c.fy + 0.004) * H - y0]; };
  const tok = (p, id, dx = 0) => { const c = co(id), [x, y] = [p[0] + dx, p[1]];
    return `<circle cx="${x}" cy="${y}" r="13" fill="${c.color}" stroke="${K.ink}" stroke-width="1.4"/><svg x="${x - 8}" y="${y - 10}" width="16" height="16" viewBox="0 0 24 24" fill="${c.ink}">${ICONS[c.symbol]}</svg>`; };
  const arrow = (a, b, bend = 0) => { const mx = (a[0] + b[0]) / 2 + bend, my = (a[1] + b[1]) / 2 - Math.abs(bend);
    return `<path d="M${a[0]},${a[1]} Q${mx},${my} ${b[0]},${b[1]}" fill="none" stroke="#C0392B" stroke-width="3" marker-end="url(#ah)"/>`; };
  const svg = marks({ at, tok, arrow });
  shoot(name, w * px, h * px, `<div style="position:relative;width:${w * px}px;height:${h * px}px;overflow:hidden">
    <img src="file://${ART}/stock.png" style="position:absolute;left:${-x0 * px}px;top:${-y0 * px}px;width:${W * px}px;height:${H * px}px">
    <svg style="position:absolute;left:0;top:0" width="${w * px}" height="${h * px}" viewBox="0 0 ${w} ${h}">
      <defs><marker id="ah" markerUnits="userSpaceOnUse" markerWidth="10" markerHeight="10" refX="8" refY="5" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="#C0392B"/></marker></defs>${svg}</svg></div>`);
}
FIG["stock-corners"] = () => {
  // lower left: a move left at the end of row 7 turns down to row 8; a move left from row 8's first space enters B
  stockCrop("stock-lower-left", [14, 300, 220, 480], ({ at, tok, arrow }) =>
    tok(at(6, 0), "TW") + arrow([at(6, 0)[0] - 4, at(6, 0)[1] + 14], [at(7, 0)[0] - 4, at(7, 0)[1] - 16], -14) +
    tok([at(7, 0)[0], at(7, 0)[1] + 6], "SV") + arrow([at(7, 0)[0] - 15, at(7, 0)[1] + 6], [at(7, -1)[0] - 2, at(7, -1)[1] + 6], 0));
  // upper right: a move right at the end of row 5 turns up to row 4; $450 stays put
  stockCrop("stock-upper-right", [560, 14, 960, 270], ({ at, tok, arrow }) =>
    tok(at(4, 11), "CC") + arrow([at(4, 11)[0] + 6, at(4, 11)[1] - 14], [at(3, 11)[0] + 6, at(3, 11)[1] + 14], 18) +
    tok(at(0, 14), "FH"));
};

// poker chips: money is not in the box; figures show it as plain chips, one color a value
export const CHIPS = { 1: ["#F4F1E8", K.ink], 5: ["#B3261E", "#FFFFFF"], 10: ["#1F5FA8", "#FFFFFF"], 25: ["#2E9E5B", "#FFFFFF"], 100: ["#26262B", "#FFFFFF"], 500: ["#7B3FA0", "#FFFFFF"] };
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

const want = process.argv.slice(2);
for (const [k, f] of Object.entries(FIG)) if (!want.length || want.includes(k)) f();
