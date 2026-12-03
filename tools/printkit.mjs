// Print sheets shared by gen-print.mjs (cards, charters) and gen-boards.mjs (boards, player aid):
// US Letter pages with @page margin 0, crop marks on the trim lines, a screen-only label per sheet.
import { K, fontFaces, BASE_CSS } from "./artkit.mjs";

export const LETTER = { portrait: { w: 215.9, h: 279.4 }, landscape: { w: 279.4, h: 215.9 } };
export const TICK = 5, TICK_GAP = 1;      // crop marks: length, and gap from the bleed (mm)
export const PX = 96 / 25.4;              // CSS px per mm
export const pxmm = (px) => px / PX;       // canvas px to mm
export const mm = (x) => `${+x.toFixed(3)}mm`;

// Crop marks in the margins, on the trim lines xs and ys, stopping TICK_GAP short of the printed area
// (box: left, top, width, height in mm, bleed included); never off the page.
// One page-sized SVG in mm: Chrome snaps HTML boxes to whole CSS px (0.26 mm) but keeps SVG paths exact.
export function cropMarks(pg, box, xs, ys) {
  if (box.left < TICK_GAP + 1 || box.top < TICK_GAP + 1) throw new Error("no margin left for crop marks");
  const top = Math.max(0, box.top - TICK_GAP - TICK), bottom = Math.min(pg.h, box.top + box.height + TICK_GAP + TICK);
  const left = Math.max(0, box.left - TICK_GAP - TICK), right = Math.min(pg.w, box.left + box.width + TICK_GAP + TICK);
  const f = (x) => +x.toFixed(3);
  const d = xs.map((x) => `M${f(x)} ${f(top)}V${f(box.top - TICK_GAP)}M${f(x)} ${f(box.top + box.height + TICK_GAP)}V${f(bottom)}`).join("") +
    ys.map((y) => `M${f(left)} ${f(y)}H${f(box.left - TICK_GAP)}M${f(box.left + box.width + TICK_GAP)} ${f(y)}H${f(right)}`).join("");
  return `<svg class="crops" viewBox="0 0 ${pg.w} ${pg.h}" width="${pg.w}mm" height="${pg.h}mm"><path d="${d}" stroke="#000" stroke-width="0.15" fill="none"/></svg>`;
}

export function chunk(arr, n) {
  const out = [];
  for (let i = 0; i < arr.length; i += n) out.push(arr.slice(i, i + n));
  return out;
}

// Duplex backs. The sheet is PORTRAIT and the printer flips it on the LONG edge, i.e. about the page's vertical
// axis: turning the sheet over that way swaps left and right but keeps top at the top. So the card printed at
// column c of a front sits behind column (cols - 1 - c) of its back, in the same row: mirror the COLUMNS of each
// row (18Dragon's MIRROR = "cols" case: portrait + long edge). Short pages are padded first so the empty places
// mirror too. A one-column sheet is its own mirror.
export function mirror(cells, cols, rows) {
  const grid = [];
  for (let r = 0; r < rows; r++) grid.push(Array.from({ length: cols }, (_, c) => cells[r * cols + c] ?? null).reverse());
  return grid.flat();
}

// a whole printable document: one <section class="sheet"> per page
export function printDoc({ title, orient, comment, css = "", sheets, fonts = "../../tools/fonts" }) {
  const pg = LETTER[orient];
  return `<!doctype html>
<html lang="en"><head><meta charset="utf-8"><title>18Colonizers · ${title}</title>
<!-- ${comment} -->
<style>${fontFaces(fonts)}${BASE_CSS}
  body{font-family:Barlow,sans-serif;color:${K.ink};background:#9a9a9a;margin:0}
  .sheet{position:relative;width:${pg.w}mm;height:${pg.h}mm;background:#fff;margin:12mm auto;overflow:hidden;box-shadow:0 1mm 4mm #0005}
  .sheet-label{position:absolute;left:4mm;right:4mm;top:1mm;font:500 2.6mm/1.25 Barlow,sans-serif;color:#777;z-index:2}
  .crops{position:absolute;left:0;top:0;z-index:1;pointer-events:none}
  ${css}
  @media print{body{background:#fff}.sheet{margin:0;box-shadow:none;break-after:page}.sheet:last-child{break-after:auto}.sheet-label{display:none}}
  @page{size:letter ${orient};margin:0}</style></head>
<body>
${sheets.map(({ label, body }) => `<section class="sheet"><div class="sheet-label">${label}</div>${body}</section>`).join("\n")}
</body></html>
`;
}
