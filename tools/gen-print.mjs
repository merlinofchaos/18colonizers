#!/usr/bin/env node
// Print-ready card and charter sheets for 18Colonizers, after 18Dragon's gen-cards.mjs / gen-private-cards.mjs.
// Usage: node tools/gen-print.mjs   then   tools/render-pdfs.sh   (the PDFs are the files to print)
//
// Writes print/cards/*.html, one US Letter PORTRAIT page per <section class="sheet">:
//   cards-single       72 share certificates, 63 x 44 mm, single-sided
//   harvesters-duplex  35 harvesters, 63 x 44 mm, front and back sheets interleaved
//   privates-duplex    7 privates, 63 x 88 mm, with a sea-blue back, interleaved
//   charters           8 charters, 190 x 123 mm, two a sheet, single-sided
// Print at 100% (actual size) on Letter; duplex files two-sided, flipping on the LONG edge.
//
// Bleed: the cards run colour to the edge, so every card is drawn 2 mm (charters 3 mm) beyond its trim on every
// side, and neighbours sit a double bleed apart. Each card edge is cut separately on a trimmer, so crop marks in
// the page margins mark both edges of every gutter. Text and symbols stay at least 3 mm inside the trim (SAFE), and
// clear of the corners the small cards have rounded off.
//
// Card faces are drawn in CSS px from the print canvas, where the artboards are true size (96 px to the inch:
// 63 mm = 238 px); the sheet geometry is in mm.
import { mkdirSync, writeFileSync, readFileSync } from "node:fs";
import { resolve } from "node:path";
import { ROOT, companies, harvesters, privates, goodsData, icon, GOODS_ART } from "./lib.mjs";
import { K, PHASE, PHASE_INK, PHASE_EDGE, fontFaces, BASE_CSS, usable, closes, rustsIn, BUILDS, TURN_STEPS, turnStep } from "./artkit.mjs";

const OUT = resolve(ROOT, "print/cards");
const PAGE = { w: 215.9, h: 279.4 }; // US Letter, portrait
const SAFE = 3;                      // mm: text and symbols inside the trim
const TICK = 5, TICK_GAP = 1;        // crop marks: length, and gap from the bleed (mm)
const PX = 96 / 25.4;                // CSS px per mm
const mm = (x) => `${+x.toFixed(3)}mm`;
const floatPct = JSON.parse(readFileSync(resolve(ROOT, "data/companies.json"), "utf8")).floatPercent;
const pad = (b, px) => `calc(${b}mm + ${px}px)`; // a bleed plus canvas pixels

// ---------------------------------------------------------------- sheets
// A deck: card trim size (mm), bleed (mm), grid, and its faces (HTML drawn in the bleed box).
function geometry(d) {
  const pw = d.w + 2 * d.bleed, ph = d.h + 2 * d.bleed; // pitch: a card with its bleed
  const gw = d.cols * pw, gh = d.rows * ph;
  const ml = (PAGE.w - gw) / 2, mt = (PAGE.h - gh) / 2;  // centred, so a mirrored back lines up with its front
  if (ml < TICK_GAP + 1 || mt < TICK_GAP + 1) throw new Error(`${d.name}: no margin left for crop marks`);
  // the trim lines: both edges of every card
  const xs = [], ys = [];
  for (let c = 0; c < d.cols; c++) xs.push(ml + c * pw + d.bleed, ml + c * pw + d.bleed + d.w);
  for (let r = 0; r < d.rows; r++) ys.push(mt + r * ph + d.bleed, mt + r * ph + d.bleed + d.h);
  return { pw, ph, gw, gh, ml, mt, xs, ys };
}

// crop marks in the margins, on the trim lines, stopping TICK_GAP short of the bleed; never off the page.
// One page-sized SVG in mm: Chrome snaps HTML boxes to whole CSS px (0.26 mm) but keeps SVG paths exact, so the
// marks fall on the computed trim lines. (A card's art may sit up to half a px off; its bleed absorbs that.)
function cropMarks(g) {
  const top = Math.max(0, g.mt - TICK_GAP - TICK), bottom = Math.min(PAGE.h, g.mt + g.gh + TICK_GAP + TICK);
  const left = Math.max(0, g.ml - TICK_GAP - TICK), right = Math.min(PAGE.w, g.ml + g.gw + TICK_GAP + TICK);
  const f = (x) => +x.toFixed(3);
  const d = g.xs.map((x) => `M${f(x)} ${f(top)}V${f(g.mt - TICK_GAP)}M${f(x)} ${f(g.mt + g.gh + TICK_GAP)}V${f(bottom)}`).join("") +
    g.ys.map((y) => `M${f(left)} ${f(y)}H${f(g.ml - TICK_GAP)}M${f(g.ml + g.gw + TICK_GAP)} ${f(y)}H${f(right)}`).join("");
  return `<svg class="crops" viewBox="0 0 ${PAGE.w} ${PAGE.h}" width="${PAGE.w}mm" height="${PAGE.h}mm"><path d="${d}" stroke="#000" stroke-width="0.15" fill="none"/></svg>`;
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
// mirror too.
export function mirror(cells, cols, rows) {
  const grid = [];
  for (let r = 0; r < rows; r++) grid.push(Array.from({ length: cols }, (_, c) => cells[r * cols + c] ?? null).reverse());
  return grid.flat();
}

function sheet(d, g, cells, label) {
  const slots = cells.map((html, i) => {
    if (html == null) return "";
    const c = i % d.cols, r = Math.floor(i / d.cols);
    return `<div class="slot" style="left:${mm(g.ml + c * g.pw)};top:${mm(g.mt + r * g.ph)};width:${mm(g.pw)};height:${mm(g.ph)}">${html}</div>`;
  }).join("");
  return `<section class="sheet"><div class="sheet-label">${label}</div>${cropMarks(g)}${slots}</section>`;
}

function deck(d) {
  const g = geometry(d), per = d.cols * d.rows, pages = chunk(d.cards, per);
  const geo = `Letter portrait ${PAGE.w} x ${PAGE.h} mm. ${d.cols} x ${d.rows} cards of ${d.w} x ${d.h} mm (trim) with ${d.bleed} mm bleed: pitch ${mm(g.pw)} x ${mm(g.ph)}, ` +
    `gutter ${mm(2 * d.bleed)}. Margins: left/right ${mm(g.ml)}, top/bottom ${mm(g.mt)}. Text at least ${SAFE} mm inside the trim.`;
  const trims = `Trim lines, from the page's top left: x = ${g.xs.map((x) => x.toFixed(2)).join(", ")} mm; y = ${g.ys.map((y) => y.toFixed(2)).join(", ")} mm.`;
  let body = "", n = 0;
  pages.forEach((page, i) => {
    const total = d.backs ? pages.length * 2 : pages.length;
    body += sheet(d, g, page.map((c) => d.front(c)), `${d.title} · page ${++n} of ${total} · sheet ${i + 1}${d.backs ? " FRONT" : ""} · ${geo}`);
    if (d.backs) body += sheet(d, g, mirror(page.map((c) => d.back(c)), d.cols, d.rows), `${d.title} · page ${++n} of ${total} · sheet ${i + 1} BACK (columns mirrored for a long-edge flip) · ${geo}`);
  });
  const css = `${fontFaces("../../tools/fonts")}${BASE_CSS}
  body{font-family:Barlow,sans-serif;color:${K.ink};background:#9a9a9a;margin:0}
  .sheet{position:relative;width:${PAGE.w}mm;height:${PAGE.h}mm;background:#fff;margin:12mm auto;overflow:hidden;box-shadow:0 1mm 4mm #0005}
  .sheet-label{position:absolute;left:4mm;right:4mm;top:1mm;font:500 2.6mm/1.25 Barlow,sans-serif;color:#777}
  .slot{position:absolute;overflow:hidden}
  .crops{position:absolute;left:0;top:0;z-index:1;pointer-events:none}
  ${d.css ?? ""}
  @media print{body{background:#fff}.sheet{margin:0;box-shadow:none;break-after:page}.sheet:last-child{break-after:auto}.sheet-label{display:none}}
  @page{size:letter portrait;margin:0}`;
  const html = `<!doctype html>
<html lang="en"><head><meta charset="utf-8"><title>18Colonizers · ${d.title}</title>
<!-- ${geo}
     ${trims}
     Print at 100% / actual size on US Letter${d.backs ? ", two-sided, flip on the LONG edge" : ", single-sided"}. Generated by tools/gen-print.mjs. -->
<style>${css}</style></head>
<body>
${body}
</body></html>
`;
  writeFileSync(resolve(OUT, `${d.name}.html`), html);
  console.log(`print/cards/${d.name}.html: ${d.cards.length} cards, ${n} pages (${geo})`);
  return { name: d.name, pages: n, g };
}

// ---------------------------------------------------------------- the faces
const SB = 2; // small-card bleed
// share certificate: a colour panel with one symbol per share and the company id at its foot; name, kind, share
const cert = ({ c, pres }) => `<div class="fill" style="display:flex;background:${K.face}">
  <div style="width:${pad(SB, 54)};flex:none;background:${c.color};color:${c.ink};padding:${pad(SB, 12)} 0 ${pad(SB, 12)} ${SB}mm;border-right:1px solid ${K.ink};display:flex;flex-direction:column;align-items:center;justify-content:space-between">
   <div style="display:flex;flex-direction:column;gap:4px">${icon(c.symbol, c.ink, "30px").repeat(pres ? 2 : 1)}</div>
   <div class="sc" style="font-size:17px;line-height:1;letter-spacing:.06em">${c.id}</div></div>
  <div style="flex:1;min-width:0;display:flex;flex-direction:column;padding:${pad(SB, 12)} ${pad(SB, 12)} ${pad(SB, 12)} 11px">
   <div class="cas" style="font-size:15px;line-height:1.1">${c.name}</div>
   <div class="sc" style="font-weight:600;font-size:13px;margin-top:3px">${pres ? "President" : "Share"}</div>
   <div style="flex:1"></div>
   <div class="sc" style="font-size:54px;line-height:.78">${pres ? 20 : 10}%</div></div></div>`;
// harvester: a phase-colour band with the phase and price, one face, and when it rusts
const harv = ({ h, f }) => { const r = rustsIn(h); return `<div class="fill" style="display:flex;flex-direction:column;background:${K.face}">
  <div class="sc" style="background:${PHASE[h.color]};color:${PHASE_INK[h.color]};display:flex;justify-content:space-between;align-items:center;padding:${pad(SB, 11)} ${pad(SB, 13)} 5px;border-bottom:1px solid ${K.ink}">
   <span class="cap" style="font-size:14px;letter-spacing:.06em">Phase ${h.phase}</span><span style="font-size:20px;line-height:1">$${h.price}</span></div>
  <div class="sc ctr" style="flex:1;font-size:66px;line-height:1">${f}</div>
  <div class="sc" style="text-align:center;padding:4px ${pad(SB, 13)} ${pad(SB, 12)};border-top:1px solid ${K.light};font-weight:600;font-size:13px">${r ? `Rusts in phase ${r}` : "Never rusts"}</div></div>`; };
// private: dark header with the name and face value, the phase band, the ability centred, income at the foot
const priv = (p) => { const [tag, col] = usable(p); return `<div class="fill" style="display:flex;flex-direction:column;background:${K.face}">
  <div style="background:${K.ink};color:${K.face};padding:${pad(SB, 13)} ${pad(SB, 13)} 10px;min-height:${pad(SB, 80)};display:flex;justify-content:space-between;align-items:flex-start;gap:8px">
   <div class="cas" style="font-size:23px;line-height:1.05">${p.name}</div>
   <div class="sc ctr" style="width:50px;height:50px;flex:none;border-radius:50%;background:${K.face};color:${K.ink};font-size:20px">$${p.face}</div></div>
  <div class="sc cap" style="padding:6px ${pad(SB, 13)};background:${PHASE[col]};color:${PHASE_INK[col]};font-size:13px;letter-spacing:.08em">${tag}</div>
  <div style="flex:1;display:flex;flex-direction:column;gap:10px;padding:12px ${pad(SB, 13)} ${pad(SB, 12)}">
   <div class="ctr" style="flex:1;text-align:center"><div style="font-size:15px;line-height:1.35">${p.text}</div></div>
   <div style="display:flex;justify-content:space-between;align-items:baseline;border-top:1px solid ${K.rule};padding-top:7px"><span style="font-size:12px;color:${K.quiet}">Pays each OR before phase ${closes}</span><span class="sc" style="font-size:20px;line-height:1">$${p.pays}</span></div></div></div>`; };
const privBack = () => `<div class="fill ctr" style="background:${K.sea}">
  <div class="abs" style="left:${pad(SB, 14)};right:${pad(SB, 14)};top:${pad(SB, 14)};bottom:${pad(SB, 14)};border:1.5px solid ${K.face}88;border-radius:4px"></div>
  <div class="cas" style="color:${K.face};font-size:34px">18Colonizers</div></div>`;

// charter: the canvas artboard (816 x 528 px, half letter) scaled uniformly to 190 mm wide; its frame colour runs into the bleed.
// The frame is a coloured background showing round the face, not a border: scaled, a border leaves a hairline seam.
const CB = 3, CHW = 190, CHH = (CHW * 528) / 816, CS = (CHW * PX) / 816;
const chip = (id) => `<div class="ctr" style="width:20px;height:20px;border-radius:3px;background:${GOODS_ART[id].color}">${icon(id, GOODS_ART[id].ink, "14px")}</div>`;
const limitRows = harvesters.reduce((a, h) => { const l = a.at(-1); if (l && l.color === h.color && l.limit === h.limit) l.to = h.phase; else a.push({ from: h.phase, to: h.phase, color: h.color, limit: h.limit }); return a; }, []);
const store = harvesters.reduce((a, h) => { while (a.length < h.storage) a.push(h.color); return a; }, []);
const storeGroups = [...new Map(harvesters.map((h) => [h.color, h.storage])).entries()];
const LBL = `font-family:'Barlow Semi Condensed',sans-serif;font-weight:700;letter-spacing:.1em;text-transform:uppercase`;
const charter = (c) => `<div class="fill" style="background:${c.color}">
 <div class="abs" style="left:${CB}mm;top:${CB}mm;width:${CHW}mm;height:${mm(CHH)};overflow:hidden">
 <div style="width:816px;height:528px;transform:scale(${CS.toFixed(5)});transform-origin:0 0;background:${c.color};padding:10px">
 <div style="height:100%;display:flex;flex-direction:column">
  <div style="display:flex;align-items:center;gap:16px;padding:12px 28px 14px;background:${c.color};color:${c.ink}">
   <div class="ctr" style="width:50px;height:50px;border-radius:50%;border:2.5px solid ${c.ink};flex:none">${icon(c.symbol, c.ink, "30px")}</div>
   <div style="display:flex;flex-direction:column;flex:1;min-width:0"><div class="cas" style="font-size:38px;line-height:1">${c.name}</div>
    <div class="sc" style="font-weight:600;font-size:13px;letter-spacing:.14em;text-transform:uppercase;opacity:.85">${c.id} · ${floatPct}% to float · Treasury 10× par</div></div>
   <div style="display:flex;flex-direction:column;align-items:flex-end;gap:3px"><div style="${LBL};font-size:12px;letter-spacing:.12em;opacity:.85">Markers</div>
    <div style="display:flex;gap:10px">${[0, 1, 2, 3].map((m) => `<div class="ctr sc" style="width:42px;height:42px;border-radius:50%;border:2px dashed ${c.ink};font-size:12px">${m ? "" : "Home"}</div>`).join("")}</div></div></div>
  <div style="display:flex;flex-direction:column;gap:12px;padding:14px 24px 12px;flex:1;min-height:0;background:${K.face}">
   <div style="display:flex;gap:20px;flex:1;min-height:0">
    <div style="width:270px;flex:none;border:2px solid ${K.ink};border-radius:4px;padding:10px 12px;background:${K.paper}"><div style="${LBL};font-size:15px">Treasury</div></div>
    <div style="flex:1;min-width:0;border:2px solid ${K.ink};border-radius:4px;padding:10px 12px;background:${K.paper};display:flex;flex-direction:column;justify-content:space-between">
     <div style="${LBL};font-size:15px">Harvesters</div>
     <div><div style="${LBL};font-size:12px;color:${K.quiet}">Operating turn</div>
      <ol style="margin:3px 0 0;padding:0 0 0 17px;font-size:12px;line-height:1.34;columns:2;column-gap:18px;color:#3A3F45">${TURN_STEPS.map((s) => `<li>${turnStep(s)}</li>`).join("")}</ol></div></div></div>
   <div style="display:flex;gap:20px;align-items:flex-start">
    <table style="width:270px;flex:none;border-collapse:collapse;font-size:12px;font-family:'Barlow Semi Condensed',sans-serif">
     <thead><tr><th style="text-align:left;padding:3px 6px;border-bottom:1px solid ${K.ink}">Phase</th><th style="text-align:right;padding:3px 6px;border-bottom:1px solid ${K.ink}">Harvester limit</th></tr></thead>
     <tbody>${limitRows.map((l) => `<tr><td style="padding:3px 6px;border-left:8px solid ${PHASE[l.color]};font-weight:500">${l.from === l.to ? l.from : `${l.from}–${l.to}`} ${l.color}</td><td style="text-align:right;padding:3px 6px;font-weight:500">${l.limit}</td></tr>`).join("")}</tbody></table>
    <div style="display:flex;flex-direction:column;gap:6px;flex:1;min-width:0"><div style="${LBL};font-size:15px">Storage</div>
     <div style="display:flex;gap:8px">${store.map((col, i) => `<div class="sc" style="width:54px;height:54px;border-radius:5px;background:${PHASE[col]};border:2px solid ${PHASE_EDGE[col]};display:flex;align-items:flex-end;justify-content:flex-end;padding:3px 6px;font-size:13px;color:${PHASE_INK[col]}">${i + 1}</div>`).join("")}</div>
     <div class="sc" style="display:flex;gap:8px;font-weight:600;font-size:12px">${storeGroups.map(([col, n], i) => { const k = n - (i ? storeGroups[i - 1][1] : 0); return `<div style="width:${k * 54 + (k - 1) * 8}px">${col[0].toUpperCase() + col.slice(1)}: ${n}</div>`; }).join("")}</div></div></div></div>
  <div style="display:flex;flex-direction:column;gap:4px;padding:8px 24px 10px;border-top:1.5px solid ${K.rule};background:${K.paper}">
   <div style="${LBL};font-size:13px">One build each OR</div>
   <div style="display:flex;align-items:flex-start;gap:18px">${BUILDS.map(([name, r, when]) => `<div style="display:flex;flex-direction:column;gap:3px"><div class="sc" style="font-size:13px">${name}</div>
     <div style="display:flex;gap:3px">${Object.entries(goodsData.recipes[r]).flatMap(([gd, n]) => Array(n).fill(chip(gd))).join("")}${when ? `<span style="font-size:12px;color:${K.quiet};align-self:center;margin-left:3px">${when}</span>` : ""}</div></div>`).join("")}
    <div style="display:flex;flex-direction:column;gap:3px"><div class="sc" style="font-size:13px">Open slot</div><div style="font-size:12px;line-height:1.3">village $${goodsData.slotFee.village} · town $${goodsData.slotFee.town} · city $${goodsData.slotFee.city}<br><span style="color:${K.quiet}">to the companies there, else the bank</span></div></div></div></div>
 </div></div></div></div>`;

// ---------------------------------------------------------------- the decks
const SMALL_CSS = `.fill{position:absolute;inset:0;overflow:hidden}`;
const certs = companies.flatMap((c) => [{ c, pres: true }, ...Array.from({ length: 8 }, () => ({ c, pres: false }))]);
// double-faced harvesters first (first face on the front, second on the back), then the single-faced (the same face both sides)
const harvCards = [...harvesters.filter((h) => h.faces.length > 1), ...harvesters.filter((h) => h.faces.length === 1)]
  .flatMap((h) => Array.from({ length: h.count }, () => h));
mkdirSync(OUT, { recursive: true });
const made = [
  deck({ name: "cards-single", title: "Share certificates (single-sided)", w: 63, h: 44, bleed: SB, cols: 3, rows: 5, cards: certs, front: cert, css: SMALL_CSS }),
  deck({ name: "harvesters-duplex", title: "Harvesters (two-sided)", w: 63, h: 44, bleed: SB, cols: 3, rows: 5, cards: harvCards,
    front: (h) => harv({ h, f: h.faces[0] }), backs: true, back: (h) => harv({ h, f: h.faces[1] ?? h.faces[0] }), css: SMALL_CSS }),
  deck({ name: "privates-duplex", title: "Privates (two-sided)", w: 63, h: 88, bleed: SB, cols: 3, rows: 2, cards: privates, front: priv, backs: true, back: privBack, css: SMALL_CSS }),
  deck({ name: "charters", title: "Charters (single-sided)", w: CHW, h: +CHH.toFixed(3), bleed: CB, cols: 1, rows: 2, cards: companies, front: charter, css: SMALL_CSS }),
];
writeFileSync(resolve(OUT, "geometry.json"), JSON.stringify(Object.fromEntries(made.map((m) => [m.name, { pages: m.pages, trimX: m.g.xs, trimY: m.g.ys, ml: m.g.ml, mt: m.g.mt }])), null, 1));
