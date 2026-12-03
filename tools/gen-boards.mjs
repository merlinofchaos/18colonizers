#!/usr/bin/env node
// Print-ready boards and player aid for 18Colonizers, built from the design canvas (design/*.dc.html, drawn at
// true trim size, 96 px to the inch) so the canvas stays the one source of each board's look.
// Usage: node tools/gen-boards.mjs   then   tools/render-pdfs.sh   (the PDFs are the files to print)
//
// Writes print/boards/*.html:
//   stock-market     979 x 739 px (10.2 x 7.7 in), one landscape sheet
//   shares           the IPO and bank pool board (979 x 1478 px, 10.2 x 15.4 in) as two halves, one landscape
//                    Letter sheet each; they are glued to card and hinged along the fold at y = 739 px
//   resource-market  979 x 739 px, one landscape sheet
//   player-aid       816 x 528 px (half letter), 5 copies, two-sided: scaled to 190 mm wide, two a portrait sheet
// Every piece has 3 mm of bleed and crop marks on its trim lines, inside the printable area (no borderless printing).
// The boards' bleed is their chart-paper ground; on the fold side of a stock market half it is the other half's art.
// The player aid's sea-blue frame runs through its bleed.
import { execFileSync } from "node:child_process";
import { mkdirSync, readFileSync, writeFileSync, rmSync } from "node:fs";
import { resolve } from "node:path";
import { ROOT } from "./lib.mjs";
import { K, fontFaces } from "./artkit.mjs";
import { LETTER, PX, pxmm, mm, cropMarks, printDoc, chunk, mirror } from "./printkit.mjs";

const OUT = resolve(ROOT, "print/boards");
const TMP = resolve(OUT, "_expand.html");
const CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome";
const BLEED = 3; // mm
mkdirSync(OUT, { recursive: true });

// an artboard as plain HTML: the expander runs its data and unrolls its repeats; keep the root element only
function artboard(name) {
  execFileSync("node", [resolve(ROOT, "tools/expand-design.mjs"), resolve(ROOT, `design/${name}.dc.html`), TMP]);
  const t = readFileSync(TMP, "utf8");
  rmSync(TMP);
  // the root starts at the first <div> of the body (the artboard's own <style> and font links come before it)
  const from = t.indexOf("<div", t.indexOf("<body>")), body = t.slice(from, t.indexOf("<script>window.onload")).trim();
  const size = /^<div style="width: (\d+)px; height: (\d+)px/.exec(body);
  if (!size) throw new Error(`${name}: the artboard's root has no px size`);
  return { html: body, w: +size[1], h: +size[2] };
}

// The fold: no box with a background, border or text of its own may cross it. Measured in the browser, with our fonts.
function checkFold(board, y) {
  const page = `<!doctype html><html><head><meta charset="utf-8"><style>${fontFaces()}body{margin:0}</style></head><body>${board.html}<pre id="o"></pre><script>
    const r = document.body.firstElementChild.getBoundingClientRect(), y = ${y}, out = { cross: [], above: 0, below: 1e9 };
    document.body.firstElementChild.querySelectorAll("*").forEach((e) => {
      const q = e.getBoundingClientRect(), s = getComputedStyle(e);
      if (!q.width || !q.height) return;
      const own = !e.firstElementChild || s.backgroundColor !== "rgba(0, 0, 0, 0)" || s.borderTopStyle !== "none" || s.borderBottomStyle !== "none";
      if (!own || q.width > r.width - 2) return; // the root and full-width wrappers carry the ground, not marks
      const t = q.top - r.top, b = q.bottom - r.top;
      if (t < y && b > y) out.cross.push(e.tagName + " " + Math.round(t) + "-" + Math.round(b) + " " + (e.textContent || "").trim().slice(0, 30));
      if (b <= y) out.above = Math.max(out.above, b); else if (t >= y) out.below = Math.min(out.below, t);
    });
    document.getElementById("o").textContent = JSON.stringify(out);</script></body></html>`;
  writeFileSync(TMP, page);
  const dom = execFileSync(CHROME, ["--headless", "--disable-gpu", "--virtual-time-budget=4000", "--window-size=1200,1600", "--dump-dom", `file://${TMP}`], { encoding: "utf8", stdio: ["ignore", "pipe", "ignore"] });
  rmSync(TMP);
  const out = JSON.parse(/<pre id="o">([^<]*)</.exec(dom)[1]);
  if (out.cross.length) throw new Error(`the fold at y = ${y} px crosses: ${out.cross.join("; ")}`);
  console.log(`fold at y = ${y} px: clear; ${y - Math.round(out.above)} px below the art above it, ${Math.round(out.below) - y} px above the art below`);
  return out;
}

// one board (or a horizontal band of one, y0 to y0 + h px) on a landscape sheet, centered, its bleed cut from the board itself
function boardSheet(board, label, y0 = 0, h = board.h) {
  const pg = LETTER.landscape, w = pxmm(board.w), th = pxmm(h);
  const box = { width: w + 2 * BLEED, height: th + 2 * BLEED };
  box.left = (pg.w - box.width) / 2; box.top = (pg.h - box.height) / 2;
  const xs = [box.left + BLEED, box.left + BLEED + w], ys = [box.top + BLEED, box.top + BLEED + th];
  const geo = `Letter landscape ${pg.w} x ${pg.h} mm. Trim ${board.w} x ${h} px = ${mm(w)} x ${mm(th)}, ${BLEED} mm bleed. ` +
    `Margins to the bleed: left/right ${mm(box.left)}, top/bottom ${mm(box.top)}. Trim lines x = ${xs.map((x) => x.toFixed(2)).join(", ")} mm, y = ${ys.map((y) => y.toFixed(2)).join(", ")} mm.`;
  return {
    geo, xs, ys,
    sheet: { label: `${label} · ${geo}`, body: cropMarks(pg, box, xs, ys) +
      `<div class="abs" style="left:${mm(box.left)};top:${mm(box.top)};width:${mm(box.width)};height:${mm(box.height)};background:${K.paper};overflow:hidden">
       <div class="abs" style="left:${BLEED}mm;top:calc(${BLEED}mm - ${y0}px)">${board.html}</div></div>` },
  };
}

function write(name, title, orient, sheets, comment) {
  writeFileSync(resolve(OUT, `${name}.html`), printDoc({ title, orient, sheets, css: ".aid > div{background-clip:padding-box !important}", comment: `${comment}\n     Generated by tools/gen-boards.mjs from design/.` }));
  console.log(`print/boards/${name}.html: ${sheets.length} page${sheets.length > 1 ? "s" : ""}`);
  return { name, pages: sheets.length };
}

const made = [], geometry = {};
// the shares board (IPO above, bank pool below), in two halves along the fold
{
  const b = artboard("SharesBoard"), fold = b.h / 2;
  if (b.w !== 979 || b.h !== 1478) throw new Error(`SharesBoard is ${b.w} x ${b.h} px, expected 979 x 1478`);
  checkFold(b, fold);
  const top = boardSheet(b, "Shares · page 1 of 2 · top half, the IPO (the fold is its bottom edge)", 0, fold);
  const bottom = boardSheet(b, "Shares · page 2 of 2 · bottom half, the bank pool (the fold is its top edge)", fold, b.h - fold);
  made.push(write("shares", "Shares: IPO and bank pool (two halves)", "landscape", [top.sheet, bottom.sheet],
    `Two halves of the 979 x 1478 px board, cut along the fold at y = ${fold} px. ${top.geo} Single-sided, 100%.`));
  geometry["shares"] = { trimX: top.xs, trimY: top.ys };
}
for (const [src, name, title] of [["StockMarketSheet", "stock-market", "Stock market"], ["ResourceMarket", "resource-market", "Resource market"]]) {
  const b = artboard(src), s = boardSheet(b, `${title} · page 1 of 1`);
  made.push(write(name, title, "landscape", [s.sheet], `${s.geo} Single-sided, 100%.`));
  geometry[name] = { trimX: s.xs, trimY: s.ys };
}
// the player aid: the half-letter faces scaled uniformly to 190 mm wide, as the charters; two a portrait sheet
{
  const front = artboard("PlayerAidFront"), back = artboard("PlayerAidBack"), COPIES = 5, PER = 2;
  const pg = LETTER.portrait, W = 190, H = (W * front.h) / front.w, S = (W * PX) / front.w;
  const pw = W + 2 * BLEED, ph = H + 2 * BLEED, gh = PER * ph;
  const box = { left: (pg.w - pw) / 2, top: (pg.h - gh) / 2, width: pw, height: gh };
  const xs = [box.left + BLEED, box.left + BLEED + W], ys = [];
  for (let r = 0; r < PER; r++) ys.push(box.top + r * ph + BLEED, box.top + r * ph + BLEED + H);
  const geo = `Letter portrait ${pg.w} x ${pg.h} mm. 1 x ${PER} faces of ${front.w} x ${front.h} px scaled ${S.toFixed(4)} to ${mm(W)} x ${mm(H)} (trim), ${BLEED} mm bleed, ` +
    `pitch ${mm(pw)} x ${mm(ph)}. Margins: left/right ${mm(box.left)}, top/bottom ${mm(box.top)}. Trim lines x = ${xs.map((x) => x.toFixed(2)).join(", ")} mm, y = ${ys.map((y) => y.toFixed(2)).join(", ")} mm.`;
  // the frame is the root's 8 px sea-blue border; its color fills the bleed behind it. Scaled, the root's own
  // background shows as a hairline under the border's outer edge, so it is clipped to the inside of the border.
  const face = (b) => `<div class="abs" style="inset:0;background:${K.sea}"><div class="abs" style="left:${BLEED}mm;top:${BLEED}mm;width:${mm(W)};height:${mm(H)};overflow:hidden">
    <div class="aid" style="width:${b.w}px;height:${b.h}px;transform:scale(${S.toFixed(5)});transform-origin:0 0">${b.html}</div></div></div>`;
  const slots = (cells) => cells.map((html, r) => (html == null ? "" : `<div class="abs" style="left:${mm(box.left)};top:${mm(box.top + r * ph)};width:${mm(pw)};height:${mm(ph)};overflow:hidden">${html}</div>`)).join("");
  const sheets = [], pages = chunk(Array(COPIES).fill(0), PER);
  pages.forEach((p, i) => {
    sheets.push({ label: `Player aid · page ${sheets.length + 1} of ${pages.length * 2} · sheet ${i + 1} FRONT · ${geo}`, body: cropMarks(pg, box, xs, ys) + slots(p.map(() => face(front))) });
    // one column: mirroring the columns for a long-edge flip leaves it as it is (see mirror())
    sheets.push({ label: `Player aid · page ${sheets.length + 1} of ${pages.length * 2} · sheet ${i + 1} BACK (long-edge flip) · ${geo}`, body: cropMarks(pg, box, xs, ys) + slots(mirror(p.map(() => face(back)), 1, PER)) });
  });
  made.push(write("player-aid", "Player aid (two-sided)", "portrait", sheets, `${geo} ${COPIES} copies. Two-sided, flip on the LONG edge, 100%.`));
  geometry["player-aid"] = { trimX: xs, trimY: ys };
}
writeFileSync(resolve(OUT, "geometry.json"), JSON.stringify(Object.fromEntries(made.map((m) => [m.name, { pages: m.pages, ...geometry[m.name] }])), null, 1));
