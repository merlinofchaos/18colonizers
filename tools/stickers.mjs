#!/usr/bin/env node
// Token sticker sheet for Silhouette Cameo Print & Cut, ported from 18Dragon's tools/stickers.py.
// Writes print/stickers/: stickers.png (US Letter, 300 DPI), stickers_cut.svg (cut circles only, registered
// to the PNG) and stickers_print_and_cut.svg (the PNG embedded with the cut circles).
//   32 company markers   10 mm: company color, symbol, ID
//   16 share price tokens 12 mm: 8 fronts and 8 backs ("operated": pale, with a bar)
//    8 revenue tokens     12 mm: the share price token's front, one side only
//   48 par disc faces    12 mm: "PAR" over the value, 8 each of 65, 70, 75, 80, 90, 100
//    1 round marker      12 mm: the round art shared with 18Dragon
// Usage: node tools/stickers.mjs
import { execFileSync } from "node:child_process";
import { mkdirSync, writeFileSync, readFileSync, existsSync } from "node:fs";
import { resolve } from "node:path";
import { ROOT, companies, ICONS } from "./lib.mjs";

const CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome";
const OUT = resolve(ROOT, "print/stickers");
mkdirSync(OUT, { recursive: true });

// ---- geometry (mm), as in 18Dragon ----
const D_SMALL = 10, D_LARGE = 12;     // company marker; price token, par disc, round marker
const REVEAL = 0.5;                   // the sticker is this much smaller in radius than the token
const BLEED = 0.6;                    // art runs this far past the cut
const SHEET_W = 215.9, SHEET_H = 279.4, PITCH_PAD = 1.2, SAFETY = 0.5, DPI = 300;
const CUT_STROKE = "#00AEEF", PT = 72 / 25.4;
const EDGE_MM = (200 / DPI) * 25.4, CORNER_MM = (422 / DPI) * 25.4; // the Cameo's no-cut border and corners

// ---- the tokens ----
const K = { face: "#FBFAF6", ink: "#1E2226", quiet: "#5A5850", pale: "#CFC9BB" };
const EDGE = (c) => ({ HH: "#8A6E00", AS: "#B35A0B", LP: "#8A8577", FH: "#0E8A5C" })[c.id] ?? c.color; // a company color that shows on the pale back
const tokens = [];
for (const c of companies) for (let i = 0; i < 4; i++) tokens.push({ kind: "marker", c, d: D_SMALL });
for (const c of companies) tokens.push({ kind: "price", c, d: D_LARGE }, { kind: "priceBack", c, d: D_LARGE });
for (const c of companies) tokens.push({ kind: "price", c, d: D_LARGE });   // the revenue token: the price token's front, no back
for (const v of [65, 70, 75, 80, 90, 100]) for (let i = 0; i < 8; i++) tokens.push({ kind: "par", v, d: D_LARGE });
tokens.push({ kind: "round", d: D_LARGE });

// ---- layout: bands by size, largest first, clear of the no-cut zones (18Dragon's paginate) ----
function cuttable(cx, cy, clear) {
  if (cx - clear < EDGE_MM || cx + clear > SHEET_W - EDGE_MM) return false;
  if (cy - clear < EDGE_MM || cy + clear > SHEET_H - EDGE_MM) return false;
  const L = cx - clear < CORNER_MM, R = cx + clear > SHEET_W - CORNER_MM, T = cy - clear < CORNER_MM, B = cy + clear > SHEET_H - CORNER_MM;
  return !((L || R) && (T || B));
}
function paginate(list) {
  const groups = new Map();
  for (const t of list) { if (!groups.has(t.d)) groups.set(t.d, []); groups.get(t.d).push(t); }
  const pages = [[]];
  let prevBottom = EDGE_MM;
  for (const d of [...groups.keys()].sort((a, b) => b - a)) {
    const toks = groups.get(d), pitch = d + PITCH_PAD, clear = d / 2 + BLEED + SAFETY;
    const x0 = EDGE_MM + clear, x1 = SHEET_W - EDGE_MM - clear, cols = Math.floor((x1 - x0) / pitch) + 1;
    const startx = (x0 + x1) / 2 - ((cols - 1) * pitch) / 2;
    let i = 0, cy = Math.max(prevBottom + clear, EDGE_MM + clear);
    while (i < toks.length) {
      if (cy + clear > SHEET_H - EDGE_MM) { pages.push([]); cy = EDGE_MM + clear; prevBottom = EDGE_MM; }
      for (let k = 0; k < cols && i < toks.length; k++) {
        const cx = startx + k * pitch;
        if (cuttable(cx, cy, clear)) pages.at(-1).push({ cx, cy, t: toks[i++] });
      }
      prevBottom = cy + clear;
      cy += pitch;
    }
  }
  return pages;
}

// ---- art: each token is a circle of the cut radius plus bleed, drawn in mm ----
const FONTS = resolve(ROOT, "tools/fonts");
const CSS = `@font-face{font-family:"BSC";src:url("file://${FONTS}/BarlowSemiCondensed-Bold.ttf")}
*{box-sizing:border-box;margin:0}body{width:${SHEET_W}mm;height:${SHEET_H}mm;position:relative;background:#fff;overflow:hidden}
.t{position:absolute;border-radius:50%;display:flex;flex-direction:column;align-items:center;justify-content:center;overflow:hidden;font-family:BSC,sans-serif;font-weight:700;line-height:1}`;
const sym = (c, fill, mm) => `<svg viewBox="0 0 24 24" style="width:${mm}mm;height:${mm}mm;fill:${fill};display:block">${ICONS[c.symbol]}</svg>`;
const roundArt = `data:image/png;base64,${readFileSync(resolve(ROOT, "tools/sticker-assets/round.png")).toString("base64")}`;
function art({ cx, cy, t }) {
  const r = t.d / 2 - REVEAL + BLEED, cut = t.d / 2 - REVEAL;
  const box = `left:${(cx - r).toFixed(3)}mm;top:${(cy - r).toFixed(3)}mm;width:${(2 * r).toFixed(3)}mm;height:${(2 * r).toFixed(3)}mm`;
  if (t.kind === "marker" || t.kind === "price") {
    const s = t.d * (t.kind === "marker" ? 0.42 : 0.44);
    return `<div class="t" style="${box};background:${t.c.color};color:${t.c.ink}">${sym(t.c, t.c.ink, s)}<div style="font-size:${(t.d * 0.24).toFixed(2)}mm;margin-top:${(t.d * 0.02).toFixed(2)}mm">${t.c.id}</div></div>`;
  }
  if (t.kind === "priceBack")
    return `<div class="t" style="${box};background:${K.pale};color:${EDGE(t.c)}"><div style="opacity:.8">${sym(t.c, EDGE(t.c), t.d * 0.44)}</div><div style="font-size:${(t.d * 0.24).toFixed(2)}mm;margin-top:${(t.d * 0.02).toFixed(2)}mm;opacity:.8">${t.c.id}</div>` +
      `<div style="position:absolute;left:${(r - cut * 0.95).toFixed(2)}mm;top:${(r - t.d * 0.045).toFixed(2)}mm;width:${(cut * 1.9).toFixed(2)}mm;height:${(t.d * 0.09).toFixed(2)}mm;background:${K.ink};transform:rotate(-38deg)"></div></div>`;
  if (t.kind === "par")
    return `<div class="t" style="${box};background:${K.face};color:${K.ink}"><div style="font-size:${(t.d * 0.15).toFixed(2)}mm;letter-spacing:.12em;color:${K.quiet}">PAR</div><div style="font-size:${(t.d * (t.v >= 100 ? 0.36 : 0.42)).toFixed(2)}mm;margin-top:${(t.d * 0.03).toFixed(2)}mm">${t.v}</div></div>`;
  if (t.kind === "round")
    return `<div class="t" style="${box};background:#fff"><img src="${roundArt}" style="width:${(2 * cut * 0.8).toFixed(2)}mm;height:${(2 * cut * 0.8).toFixed(2)}mm;object-fit:contain"></div>`;
}

const circles = (page) => page.map(({ cx, cy, t }) => `<circle cx="${(cx * PT).toFixed(3)}" cy="${(cy * PT).toFixed(3)}" r="${((t.d / 2 - REVEAL) * PT).toFixed(3)}" fill="none" stroke="${CUT_STROKE}" stroke-width="0.5"/>`).join("\n");
const svgHead = `xmlns="http://www.w3.org/2000/svg" width="${(SHEET_W / 25.4).toFixed(4)}in" height="${(SHEET_H / 25.4).toFixed(4)}in" viewBox="0 0 ${(SHEET_W * PT).toFixed(3)} ${(SHEET_H * PT).toFixed(3)}"`;

const pages = paginate(tokens);
pages.forEach((page, n) => {
  const name = pages.length > 1 ? `stickers-${n + 1}` : "stickers";
  const html = resolve(OUT, "_tmp.html"), png = resolve(OUT, `${name}.png`);
  writeFileSync(html, `<!doctype html><html><head><meta charset="utf-8"><style>${CSS}</style></head><body>${page.map(art).join("")}</body></html>`);
  // 1 CSS px = 1/96 in, so a scale of DPI/96 gives exactly DPI dots per inch
  execFileSync(CHROME, ["--headless", "--disable-gpu", "--hide-scrollbars", `--force-device-scale-factor=${DPI / 96}`, "--virtual-time-budget=4000",
    `--window-size=${Math.round((SHEET_W / 25.4) * 96)},${Math.round((SHEET_H / 25.4) * 96)}`, `--screenshot=${png}`, `file://${html}`], { stdio: "ignore" });
  if (!existsSync(png)) throw new Error("Chrome wrote no PNG");
  writeFileSync(resolve(OUT, `${name}_cut.svg`), `<svg ${svgHead}>\n<g id="cut">\n${circles(page)}\n</g>\n</svg>\n`);
  const b64 = readFileSync(png).toString("base64");
  writeFileSync(resolve(OUT, `${name}_print_and_cut.svg`), `<svg ${svgHead} xmlns:xlink="http://www.w3.org/1999/xlink">\n<image x="0" y="0" width="${(SHEET_W * PT).toFixed(3)}" height="${(SHEET_H * PT).toFixed(3)}" preserveAspectRatio="none" xlink:href="data:image/png;base64,${b64}"/>\n<g id="cut">\n${circles(page)}\n</g>\n</svg>\n`);
  console.log(`${name}: ${page.length} stickers`);
});
console.log(`${tokens.length} stickers on ${pages.length} sheet${pages.length > 1 ? "s" : ""} in print/stickers`);
