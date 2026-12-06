#!/usr/bin/env node
// Builds the Tabletop Simulator save from data/ and print/tts/art.
// Usage: node tools/gen-tts.mjs [--base-url URL] [--install]
//   --base-url  where the art is served from. Default: file:// paths to this folder (solo testing only).
//   --install   copy the save into TTS's Saves folder as 18Colonizers.json, unless TTS has saved over that file
//               (a game may be in it); --force replaces it anyway.
import { readFileSync, writeFileSync, existsSync, copyFileSync, unlinkSync } from "node:fs";
import { execFileSync } from "node:child_process";
import { createHash } from "node:crypto";
import { mkdirSync, rmSync } from "node:fs";
import { resolve } from "node:path";
import { homedir } from "node:os";
import { ROOT, ART, companies, harvesters, privates, goods, goodsData, market, hexes, corners, edges, SEATS, SEAT, SITE, SITE_BASE, SITE_H, ROAD, MARKER, CARD, SMALL, HARV_SLOTS, CHARTER, GOODS_ART } from "./lib.mjs";

import { panelXml } from "./panel.mjs";

const arg = (n) => { const i = process.argv.indexOf(`--${n}`); return i < 0 ? null : process.argv[i + 1]; };
// TTS caches every image and mesh by URL forever, so a changed file needs a new name. The save points at
// copies named by content hash in print/tts/live; the same folder is what would be published.
const LIVE = resolve(ROOT, "print/tts/live");
const BASE = (arg("base-url") ?? `file://${LIVE}`).replace(/\/+$/, "");
const hashed = new Map();
const used = new Set();
const url = (f) => {
  used.add(f);
  if (!hashed.has(f)) {
    const src = resolve(ART, f);
    const h = existsSync(src) ? createHash("sha256").update(readFileSync(src)).digest("hex").slice(0, 10) : "missing";
    hashed.set(f, f.replace(/(\.\w+)$/, `.${h}$1`));
  }
  return `${BASE}/${hashed.get(f)}`;
};
const L = JSON.parse(readFileSync(resolve(ART, "layout.json"), "utf8"));

// ---------------------------------------------------------------- scale facts (measured by 18Dragon)
const TILE_D = 2.0;   // a Custom_Tile at scale 1 is 2.0 deep; its width follows the image aspect
const BLOCK = 1.03;   // a BlockSquare at scale 1, measured in game from a road against its hex edge
const EDGE = 1.6;     // hex edge in table units
const HEX_Y = 1.06, TOP = 1.13, MAT_Y = 1.1;

// ---------------------------------------------------------------- helpers
const guids = new Map();
function guid(k) {
  let h = 0xcbf29ce484222325n;
  for (const ch of k) h = ((h ^ BigInt(ch.charCodeAt(0))) * 0x100000001b3n) & ((1n << 64n) - 1n);
  const g = (h & 0xffffffn).toString(16).padStart(6, "0");
  if (guids.has(g)) throw new Error(`GUID collision: ${k} / ${guids.get(g)}`);
  guids.set(g, k);
  return g;
}
const guidFor = (k) => { for (const [g, key] of guids) if (key === k) return g; throw new Error(`no object ${k}`); };
const rgb = (hex) => ({ r: parseInt(hex.slice(1, 3), 16) / 255, g: parseInt(hex.slice(3, 5), 16) / 255, b: parseInt(hex.slice(5, 7), 16) / 255 });
const objects = [];
function make(Name, k, p, o = {}) {
  const s = typeof o.scale === "number" ? { x: o.scale, y: o.scale, z: o.scale } : o.scale ?? { x: 1, y: 1, z: 1 };
  return {
    GUID: guid(k), Name,
    Transform: { posX: p.x, posY: p.y, posZ: p.z, rotX: 0, rotY: o.rotY ?? 180, rotZ: 0, scaleX: s.x, scaleY: s.y, scaleZ: s.z },
    Nickname: o.name ?? "", Description: o.desc ?? "", GMNotes: k, ColorDiffuse: o.color ?? { r: 1, g: 1, b: 1 },
    Locked: !!o.locked, Grid: false, Snap: o.snap ?? !!o.tags, IgnoreFoW: false, MeasureMovement: false, DragSelectable: true,
    Autoraise: true, Sticky: o.sticky ?? true, Tooltip: true, GridProjection: false, HideWhenFaceDown: false, Hands: false,
    LuaScript: "", LuaScriptState: "", XmlUI: "", ...(o.tags ? { Tags: o.tags } : {}), ...(o.extra ?? {}),
  };
}
const put = (o) => (objects.push(o), o);
const tile = (k, img, p, depth, o = {}) => make("Custom_Tile", k, p, {
  ...o, scale: { x: depth / TILE_D, y: 1, z: depth / TILE_D },
  extra: { CustomImage: { ImageURL: url(img), ImageSecondaryURL: "", ImageScalar: 1, WidthScale: 0, CustomTile: { Type: 0, Thickness: 0.1, Stackable: false, Stretch: true } } },
});
const block = (k, p, size, o = {}) => make("BlockSquare", k, p, { ...o, rotY: o.rotY ?? 0, scale: { x: size.x / BLOCK, y: size.y / BLOCK, z: size.z / BLOCK } });
const model = (k, mesh, img, p, scale, o = {}) => make("Custom_Model", k, p, {
  ...o, rotY: o.rotY ?? 0, scale,
  extra: { ...(o.extra ?? {}), CustomMesh: { MeshURL: url(mesh), DiffuseURL: url(img), NormalURL: "", ColliderURL: url(mesh), Convex: o.convex ?? true, MaterialIndex: 1, TypeIndex: 0, CastShadows: true } },
});
const bag = (k, p, name, color, content) => put(make("Infinite_Bag", k, p, { name, color: rgb(color), locked: true, scale: 0.6, extra: { MaterialIndex: -1, MeshIndex: -1, Bag: { Order: 0 }, ContainedObjects: [content] } }));
// a point on a mat, from fractions of its image (origin top left)
const onMat = (m, fx, fy) => ({ x: m.x + (fx - 0.5) * m.w, y: m.y, z: m.z + (0.5 - fy) * m.d });
const snaps = [];
const snap = (p, tag, rot) => snaps.push({ Position: { x: p.x, y: p.y, z: p.z }, ...(rot === undefined ? {} : { Rotation: { x: 0, y: rot, z: 0 } }), Tags: [tag] });

// ---------------------------------------------------------------- the island
const IS = { x: 0, z: 3 };
const CH_D = CHARTER.d, CH_W = (CH_D * L.charter.w) / L.charter.h; // charter size
const spot = (p) => ({ x: IS.x + p.x * EDGE, z: IS.z + p.y * EDGE });
const spots = hexes.map(spot);
const goodsList = goods.flatMap((g) => Array(g.tiles).fill(g));
const hexGuids = goodsList.map((g, i) => put(model(`hex:${g.id}:${i}`, "hex.obj", `hex-${g.id}.png`, { x: spots[i].x, y: HEX_Y, z: spots[i].z },
  { x: EDGE * 0.985, y: 1, z: EDGE * 0.985 }, { name: g.name, locked: true, snap: false })).GUID);
// the sea frame: the print frame's band, flush with the hex tops
put(model("sea frame", "sea-frame.obj", "blank.png", { x: IS.x, y: HEX_Y, z: IS.z }, { x: EDGE, y: 0.12, z: EDGE }, { name: "Sea", color: rgb("#0353BA"), locked: true, snap: false, convex: false }));
const FRAME = (16 / 38) * EDGE; // its width beyond the island's outermost corners
for (const c of corners) { const s = spot(c); snap({ x: s.x, y: TOP, z: s.z }, "site"); }
for (const e of edges) { const s = spot(e); snap({ x: s.x, y: TOP, z: s.z }, "road", (360 - e.deg) % 180); }

// ---------------------------------------------------------------- mats
const mat = (k, img, x, z, d, size) => { put(tile(k, img, { x, y: 1, z }, d, { locked: true, name: k })); return { k, x, z, d, w: (d * size.w) / size.h, y: MAT_Y }; };
// The three print boards at one scale, left to right: shares, stock market, resource market, their top edges in line.
const BOARD = 0.0175, BOARD_TOP = 26, BOARD_GAP = 0.3; // table units per design pixel
const boardAt = (k, img, size, x) => mat(k, img, x, BOARD_TOP - (size.h * BOARD) / 2, size.h * BOARD, size);
const sharesMat = boardAt("Shares", "shares.png", L.shares, -(L.stock.w * BOARD) / 2 - BOARD_GAP - (L.shares.w * BOARD) / 2);
const stockMat = boardAt("Stock market", "stock.png", L.stock, 0);
const goodsMat = boardAt("Resource market", "goods.png", L.goods, (L.stock.w * BOARD) / 2 + BOARD_GAP + (L.goods.w * BOARD) / 2);
// no snap points on the price cells: the script seats and stacks market tokens itself
const cellSpots = L.stock.cells.map((c) => { const p = onMat(stockMat, c.fx, c.fy); return { x: +p.x.toFixed(4), z: +p.z.toFixed(4), value: c.value, bankrupt: !!c.bankrupt, row: c.row, col: c.col, par: !!c.par, yellow: !!c.yellow }; });
const TOKEN_H = 0.1;
const roundSpots = L.shares.rounds.map((r) => onMat(sharesMat, r.fx, r.fy));
const phaseSpots = L.stock.phases.map((p) => onMat(stockMat, p.fx, p.fy));
roundSpots.forEach((p) => snap(p, "round"));
phaseSpots.forEach((p) => snap(p, "phase"));
// a par disc spot beside each company's IPO space; the script puts the disc there, a snap point catches a hand-placed one
const at2 = (f) => { const p = onMat(sharesMat, f.fx, f.fy); return { x: +p.x.toFixed(4), z: +p.z.toFixed(4) }; };
const parSpots = L.shares.parSpots.map(at2);
parSpots.forEach((p) => snap({ ...p, y: MAT_Y }, "par"));
const ipoSpots = L.shares.ipo.map((s) => onMat(sharesMat, s.fx, s.fy));
const poolSpots = L.shares.pool.map((s) => onMat(sharesMat, s.fx, s.fy)); // certificates are seated by the script
const seatMats = SEATS.map(([n], i) => mat(`seat:${n}`, `seat-${n}.png`, (i - 2) * 10.4, -15, SEAT.d, { w: SEAT.w, h: SEAT.d }));

// ---------------------------------------------------------------- settlements and roads: endless bags
// in a row right above the island, between it and the stock market
const tray = { x: 0, z: (IS.z + 4 * EDGE + FRAME + stockMat.z - stockMat.d / 2) / 2 };
Object.entries(SITE).forEach(([kind, dia], i) => {
  const wells = L.wells[kind].map(([x, y]) => ({ Position: { x: x, y: 0.6, z: -y }, Tags: ["marker"] }));
  const item = model(`piece:${kind}`, `site-${kind}.obj`, `site-${kind}.png`, { x: 0, y: 0, z: 0 }, { x: dia, y: SITE_H, z: dia },
    { name: kind[0].toUpperCase() + kind.slice(1), tags: ["site"], extra: { AttachedSnapPoints: wells } });
  bag(`bag:${kind}`, { x: tray.x - 3.3 + i * 2.2, y: 1.2, z: tray.z }, `${kind}${{ town: " (6 in all)", city: " (3 in all; its town goes back)" }[kind] ?? " (endless)"}`, "#8d8472", item);
});
bag("bag:road", { x: tray.x + 3.3, y: 1.2, z: tray.z }, "Roads (endless)", "#8A5C45",
  block("piece:road", { x: 0, y: 0, z: 0 }, { x: ROAD.len, y: ROAD.h, z: ROAD.wid }, { name: "Road", color: rgb("#8A5C45"), tags: ["road"] }));
const goodsOut = goods.map((g, i) => {
  const col = L.goods.cols[i];
  if (!market.goods.receive.includes(g.start)) throw new Error(`${g.name} starts at $${g.start}, which isn't a price`);
  const step = col.steps.find((s) => s.price === g.start);
  const at = onMat(goodsMat, step.fx, step.fy);
  for (const s of col.steps) snap(onMat(goodsMat, s.fx, s.fy), "price-marker");
  const m = put(block(`price:${g.id}`, { x: at.x, y: MAT_Y + 0.15, z: at.z }, { x: 0.5, y: 0.25, z: 0.5 }, { name: `${g.name} price`, color: rgb(GOODS_ART[g.id].color), tags: ["price-marker"] }));
  const bx = onMat(goodsMat, col.stock.box.fx, col.stock.box.fy);
  const steps = col.steps.map((s) => { const q = onMat(goodsMat, s.fx, s.fy); return { price: s.price, x: q.x, z: q.z }; });
  if (!Number.isInteger(g.stock)) throw new Error(`${g.name} has no opening stock`);
  return { id: g.id, name: g.name, startStock: g.stock, steps, color: rgb(GOODS_ART[g.id].color), slotX: ((CHARTER.goods.x0 + CHARTER.goods.dx * i) / CHARTER.w - 0.5) * CH_W, slotZ: (0.5 - CHARTER.goods.y / CHARTER.h) * CH_D, boxX: bx.x - goodsMat.x, boxZ: bx.z - goodsMat.z - 0.2, marker: m.GUID, start: { x: at.x, z: at.z } };
});

// ---------------------------------------------------------------- cards
// Certificates: small in a player's area, where two fit side by side next to a charter; full size on the shares
// board, filling its IPO and pool spaces as the print certificates do (63 x 44 mm in a 238 x 166 px space).
const CARD_SCALE = CARD.scale, CERT_SCALE = 0.42, BOARD_CERT = +((CARD.scale * (238 * BOARD - 0.2)) / CARD.w).toFixed(3);
const deckDef = (id, face, backImg, unique) => ({ [id]: { FaceURL: url(face), BackURL: url(backImg), NumWidth: 0, NumHeight: 0, BackIsHidden: true, UniqueBack: unique, Type: 0 } });
const DECKS = {
  certs: { id: 1, s: L.sheets.certs, back: "card-back.png", unique: false },
  harvesters: { id: 2, s: L.sheets.harvesters, back: "harvesters-back.png", unique: true },
  privates: { id: 3, s: L.sheets.privates, back: "card-back.png", unique: false },
};
let seq = 0;
function cardOf(deck, index, name, p, tags, onBoard = false) {
  const d = DECKS[deck], def = deckDef(d.id, `${d.s.name}.png`, d.back, d.unique);
  def[d.id].NumWidth = d.s.cols; def[d.id].NumHeight = d.s.rows;
  const cs = deck === "certs" ? (onBoard ? BOARD_CERT : CERT_SCALE) : CARD_SCALE;
  tags ??= deck === "harvesters" ? ["harv"] : deck === "privates" ? ["private"] : undefined;
  return make("Card", `card:${deck}:${index}:${seq++}`, p, { name, scale: { x: cs, y: 1, z: cs }, snap: false, tags,
    extra: { CardID: d.id * 100 + index, SidewaysCard: false, CustomDeck: def } });
}
function pile(k, deck, cards, p) {
  if (cards.length === 1) return put(cardOf(deck, cards[0].i, cards[0].n, p));
  const inside = cards.map((c, j) => cardOf(deck, c.i, c.n, { ...p, y: p.y + j * 0.02 }, deck === "certs" ? ["cert"] : ["harv"], deck === "certs"));
  const cs = deck === "certs" ? BOARD_CERT : CARD_SCALE; // certificate piles start in the IPO
  return put(make("Deck", k, p, { scale: { x: cs, y: 1, z: cs }, snap: deck === "certs", tags: deck === "certs" ? ["cert"] : ["harv"],
    extra: { SidewaysCard: false, DeckIDs: inside.map((c) => c.CardID), CustomDeck: inside[0].CustomDeck, ContainedObjects: inside } }));
}
// the right-hand column, under the resource market: harvesters in phase order, then the privates
const COLX = goodsMat.x - 5.4, COLZ = goodsMat.z - goodsMat.d / 2 - 1.3;
const harvAt = (i) => ({ x: COLX + (i % 4) * 3.6, z: COLZ - Math.floor(i / 4) * 2.2 });
harvesters.forEach((h, i) => pile(`deck:harvester:${h.phase}`, "harvesters", Array.from({ length: h.count }, () => ({ i, n: `${h.phase}: ${h.faces.join(" / ")}, $${h.price}` })),
  { ...harvAt(i), y: 1.2 }));
privates.forEach((p, i) => put(cardOf("privates", i, `${p.name}, $${p.face}, pays $${p.pays}`, { x: COLX + (i % 4) * 3.6, z: COLZ - 5 - Math.floor(i / 4) * 2.2, y: 1.2 })));

// ---------------------------------------------------------------- companies: charter, certificates, markers, treasury
const priceTokens = [], revenueTokens = [];
// Unstarted companies wait on a shelf behind the table. The charter is sticky: dragging it carries its
// markers and treasury along to a player's area.
const SHELF = { x: 0, z: 34, w: 31, d: 9.4 };
put(block("shelf", { x: SHELF.x, y: 0.75, z: SHELF.z }, { x: SHELF.w, y: 0.4, z: SHELF.d }, { name: "Companies not yet started", color: { r: 0.36, g: 0.25, b: 0.15 }, locked: true, snap: false }));
// the revenue track, behind the table at the shelf's left end, where every company's token is in reach
const revenueMat = (() => { const d = L.revenue.h * BOARD, w = L.revenue.w * BOARD;
  return mat("Revenue track", "revenue.png", SHELF.x - SHELF.w / 2 - BOARD_GAP - w / 2, SHELF.z, d, L.revenue); })();
const revenueSpots = L.revenue.spaces.map((s) => { const p = onMat(revenueMat, s.fx, s.fy); return { x: +p.x.toFixed(4), z: +p.z.toFixed(4) }; });
companies.forEach((c, i) => {
  const x = SHELF.x + ((i % 5) - 2) * 6, z = SHELF.z + (i < 5 ? 2.2 : -2.2);
  const charter = { x, z, w: CH_W, d: CH_D, y: MAT_Y };
  put(tile(`charter:${c.id}`, `charter-${c.id}.png`, { x, y: 1, z }, CH_D, { name: c.name, locked: true, sticky: true }));
  // the four marker circles, measured from the charter art
  for (let m = 0; m < 4; m++) {
    const p = onMat(charter, (CHARTER.markers.x0 + m * CHARTER.markers.dx) / CHARTER.w, CHARTER.markers.y / CHARTER.h);
    put(model(`marker:${c.id}:${m}`, "disc.obj", `marker-${c.id}.png`, { x: p.x, y: 1.25, z: p.z }, { x: MARKER, y: 0.16, z: MARKER }, { name: `${c.name} marker`, tags: ["marker"] }));
  }
  const p = onMat(charter, CHARTER.tokens.price, CHARTER.tokens.fy);
  priceTokens.push(put(model(`price:${c.id}`, "token.obj", `token-${c.id}.png`, { x: p.x, y: 1.25, z: p.z }, { x: 0.5, y: TOKEN_H, z: 0.5 }, { name: `${c.name} share price (stock market)`, tags: ["price"] })).GUID);
  // the revenue token: the share price token's face, with no back; it waits on the charter beside it
  const r = onMat(charter, CHARTER.tokens.price + 0.07, CHARTER.tokens.fy);
  revenueTokens.push(put(model(`revenue:${c.id}`, "token.obj", `token-${c.id}.png`, { x: r.x, y: 1.25, z: r.z }, { x: 0.5, y: TOKEN_H, z: 0.5 }, { name: `${c.name} revenue (revenue track)`, tags: ["revenue"] })).GUID);
  // certificates: the IPO column on the stock market
  pile(`deck:certs:${c.id}`, "certs", [...Array.from({ length: 8 }, () => ({ i: 2 * i + 1, n: `${c.name} 10%` })), { i: 2 * i, n: `${c.name} 20% president` }],
    { x: ipoSpots[i].x, y: 1.25, z: ipoSpots[i].z });
});

// ---------------------------------------------------------------- par discs: eight of each pair, stacked in the supply
// The same size as the share price token, so bigger than a marker. Face up shows the lower par, flipped the higher.
// on the shares board, in the band between the last row of the IPO and the fold, under the Players table
const PARDISC = (() => { const p = onMat(sharesMat, 0.8, 0.479); return { x: p.x, dx: 0.8, z: p.z, n: 8 }; })();
const parDiscs = L.stock.parPairs.map((values, k) => ({ values, guids: Array.from({ length: PARDISC.n }, (_, j) =>
  put(model(`pardisc:${values.join("-")}:${j}`, "token.obj", `pardisc-${values.join("-")}.png`, { x: PARDISC.x + k * PARDISC.dx, y: 1.2 + j * (TOKEN_H + 0.02), z: PARDISC.z }, { x: 0.5, y: TOKEN_H, z: 0.5 },
    { name: `Par disc ${values.join(" | ")}`, tags: ["par"] })).GUID) }));
for (const v of L.stock.pars) if (!parDiscs.some((d) => d.values.includes(v))) throw new Error(`no par disc shows ${v}`);

// ---------------------------------------------------------------- the bandit (a variant; "robber" in the code): beside the island when in use, on the shelf when not
const ROBBER_HOME = { x: IS.x - 4.4 * EDGE, y: 1.4, z: IS.z + 4 * EDGE }, ROBBER_AWAY = { x: 13.5, y: 1.5, z: 34 };
const robberPiece = put(model("robber", "pawn.obj", "robber.png", ROBBER_AWAY, { x: 1.1, y: 1.1, z: 1.1 }, { name: "Bandit (variant)", tags: ["robber"] }));

// ---------------------------------------------------------------- money, round marker, plate
const seatPlates = SEATS.map(([n, c], i) => put(block(`cash plate:${n}`, { x: seatMats[i].x, y: 1.12, z: seatMats[i].z + SEAT.d / 2 - 0.95 }, { x: 2.6, y: 0.08, z: 1 }, { name: `${n} player's cash`, color: rgb(c), locked: true })));
SEATS.forEach(([n, c], i) => put(make("HandTrigger", `hand:${n}`, { x: seatMats[i].x, y: 2.5, z: -30 }, { rotY: 0, locked: true, color: { ...rgb(c), a: 0 }, scale: { x: 4, y: 3, z: 4 }, extra: { FogColor: n } })));
// a TTS counter shows four digits, and the bank needs five; the script works it out from everyone else's money
const flipAt = { x: COLX + 7.4, z: COLZ - 11.6 }; // under the privates
const flipPlate = put(block("flip plate", { x: flipAt.x, y: 1.05, z: flipAt.z }, { x: 5, y: 0.06, z: 0.7 }, { name: "End of OR", color: { r: 0.2, g: 0.2, b: 0.22 }, locked: true }));
const bankPlate = put(block("bank plate", { x: COLX + 2.6, y: 1.05, z: COLZ - 10 }, { x: 2.4, y: 0.1, z: 1.4 }, { name: "Bank", color: { r: 0.1, g: 0.1, b: 0.1 }, locked: true }));
const roundMarker = put(block("round marker", { x: roundSpots[0].x, y: 1.25, z: roundSpots[0].z }, { x: 0.5, y: 0.3, z: 0.5 }, { name: "Round", color: { r: 0.8, g: 0.2, b: 0.15 }, tags: ["round"] }));
const phaseMarker = put(block("phase marker", { x: phaseSpots[0].x, y: 1.25, z: phaseSpots[0].z }, { x: 0.36, y: 0.3, z: 0.36 }, { name: "Phase", color: { r: 0.1, g: 0.1, b: 0.1 }, tags: ["phase"] }));
const prioritySpots = seatMats.map((m) => ({ x: m.x - 3.6, z: m.z + SEAT.d / 2 - 0.95 })); // beside the player's money
const priority = put(model("priority", "tophat.obj", "blank.png", { x: prioritySpots[0].x, y: 1.35, z: prioritySpots[0].z }, 1.1, { name: "Priority deal", color: { r: 0.12, g: 0.12, b: 0.14 }, tags: ["priority"] }));
const plate = put(block("new game plate", { x: COLX + 9.6, y: 1.05, z: COLZ - 9.6 }, { x: 2.6, y: 0.1, z: 2.6 }, { name: "New game", color: { r: 0.2, g: 0.2, b: 0.22 }, locked: true }));

// ---------------------------------------------------------------- script and save
// what New Game leaves alone. Everything else (charters too, though they are locked) is laid out afresh.
const isFixed = (o) => (o.Locked || o.Name === "HandTrigger") && !o.GMNotes.startsWith("charter:");
// harvesters and privates on a charter are drawn small: measured from the charter's center
// a player's area, across: a charter, then the president's certificate, then the other shares
const CERT_W = CARD.w * (CERT_SCALE / CARD_SCALE), GAP = 0.1;
const PRES_X = -SEAT.w / 2 + 0.15 + CH_W + GAP + CERT_W / 2, SHARE_X = PRES_X + CERT_W + GAP;
if (SHARE_X + CERT_W / 2 > SEAT.w / 2) throw new Error("certificates don't fit in a player's area");
const data = {
  plate: plate.GUID, robber: robberPiece.GUID, robberHome: ROBBER_HOME, robberAway: ROBBER_AWAY, hexes: hexGuids, spots, hexY: HEX_Y, matY: MAT_Y + 0.15, goods: goodsOut,
  cash: Object.fromEntries(Object.entries(market.players).map(([n, p]) => [n, p.cash])),
  certLimit: Object.fromEntries(Object.entries(market.players).map(([n, p]) => [n, p.certLimit])),
  bank: market.bank, ceilings: market.stock.ceilings, pieces: goodsData.pieces, cubes: goodsData.cubes, bankPlate: bankPlate.GUID, priority: priority.GUID, flipPlate: flipPlate.GUID, cells: cellSpots, pars: L.stock.pars.map((value) => ({ value })), parDiscs, cardY: MAT_Y + 0.12, slot: { w: 238 * BOARD, d: 166 * BOARD },
  boardCert: BOARD_CERT, seatCert: CERT_SCALE, sharesBoard: { x: sharesMat.x, z: sharesMat.z, w: sharesMat.w, d: sharesMat.d },
  goodsMat: guidFor("Resource market"), privates: privates.map((p) => ({ name: p.name, face: p.face, pays: p.pays, effect: p.effect, from: p.from, upto: p.until, text: p.text })),
  harvesters: harvesters.map((h, i) => ({ phase: h.phase, color: h.color, faces: h.faces, price: h.price, limit: h.limit, ors: h.ors, rusts: h.rusts ?? undefined, closesPrivates: !!h.closesPrivates, ...harvAt(i) })),
  fullCard: CARD_SCALE, smallCard: SMALL, harvSlots: HARV_SLOTS,
  charterW: CH_W, charterD: CH_D, certRow: 1.45, certD: 1.63 * (CERT_SCALE / CARD_SCALE), certW: CERT_W, charterY: 1.12, presX: PRES_X, shareX: SHARE_X,
  fixed: objects.filter((o) => isFixed(o)).map((o) => o.GUID), harvX: -0.25 * CH_W, harvZ: -0.22 * CH_D,
  seats: SEATS.map(([color], i) => ({ color, counter: `pl:${color}`, priority: prioritySpots[i], plate: seatPlates[i].GUID, x: seatMats[i].x, z: seatMats[i].z, w: seatMats[i].w, d: seatMats[i].d })),
  pay: market.goods.pay, import: market.goods.import, recipes: goodsData.recipes, slotFee: goodsData.slotFee,
  phaseNumbers: harvesters.map((h) => h.phase), phaseLimits: harvesters.map((h) => h.limit), phaseStorage: harvesters.map((h) => h.storage),
  companies: companies.map((c, i) => ({ id: c.id, name: c.name, color: c.color, ink: c.ink, charter: guidFor(`charter:${c.id}`), counter: `co:${c.id}`, parSpot: parSpots[i], token: priceTokens[i], ipo: { x: ipoSpots[i].x, z: ipoSpots[i].z }, pool: { x: poolSpots[i].x, z: poolSpots[i].z } })), tokenH: TOKEN_H, tokenY: MAT_Y + TOKEN_H / 2 + 0.01, priceTokens, revenueTokens, revenueSpots,
  roundMarker: roundMarker.GUID, roundSpots, phaseMarker: phaseMarker.GUID, phaseSpots, phaseORs: harvesters.map((h) => h.ors), phaseExports: harvesters.map((h) => market.goods.exports[h.color]), riseBelow: market.goods.riseBelow, fallAbove: market.goods.fallAbove, riseTwoAt: market.goods.riseTwoAt, fallTwoFrom: market.goods.fallTwoFrom,
};
const lua = (readFileSync(resolve(ROOT, "tools/tts.lua"), "utf8") + "\n" + readFileSync(resolve(ROOT, "tools/panel.lua"), "utf8") + "\n" + readFileSync(resolve(ROOT, "tools/stock.lua"), "utf8") + "\n" + readFileSync(resolve(ROOT, "tools/turns.lua"), "utf8") + "\n" + readFileSync(resolve(ROOT, "tools/auction.lua"), "utf8") + "\n" + readFileSync(resolve(ROOT, "tools/harvest.lua"), "utf8") + "\n" + readFileSync(resolve(ROOT, "tools/robber.lua"), "utf8") + "\n" + readFileSync(resolve(ROOT, "tools/undo.lua"), "utf8")
  + "\nSTART = {\n" + objects.filter((o) => !isFixed(o)).map((o) => {
    const t = o.Transform; // the JSON stays text: TTS parses it natively when it is spawned, and only if it is needed
    return `{ guid = "${o.GUID}", key = "${o.GMNotes}", deck = ${o.Name === "Deck"}, lock = ${o.Locked}, x = ${t.posX}, y = ${t.posY}, z = ${t.posZ}, ry = ${t.rotY}, json = [==[${JSON.stringify(o)}]==] },`;
  }).join("\n") + "\n}\n").replace("{{DATA}}", () => JSON.stringify(data));
const xml = panelXml(goods, companies, harvesters, privates);
const tags = ["robber", "site", "road", "marker", "price", "price-marker", "round", "phase", "par", "cert", "priority", "harv", "private"];
const save = {
  SaveName: arg("out")?.endsWith("-online") ? "18Colonizers online" : "18Colonizers", GameMode: "18Colonizers", Gravity: 0.5, PlayArea: 1, Date: "", Table: "Table_Custom_Square", TableURL: url("felt.png"),
  Sky: "", Note: "", Rules: "", VersionNumber: "", LuaScript: lua, LuaScriptState: "", XmlUI: xml,
  CustomUIAssets: goods.map((g) => ({ Type: 0, Name: `good-${g.id}`, URL: url(`good-${g.id}.png`) })),
  Grid: { Type: 0, Lines: false, Color: { r: 0, g: 0, b: 0 }, Opacity: 0.75, ThickLines: false, Snapping: false, Offset: false, BothSnapping: false, xSize: 2, ySize: 2, PosOffset: { x: 0, y: 1, z: 0 } },
  Lighting: { LightIntensity: 0.54, LightColor: { r: 1, g: 1, b: 1 }, AmbientIntensity: 1.3, AmbientColor: { r: 0.5, g: 0.5, b: 0.5 }, AmbientType: 0, ReflectionIntensity: 1, LutContribution: 1 },
  Hands: { Enable: true, DisableUnused: true, Hiding: 2 },
  Turns: { Enable: false, Type: 0, TurnOrder: [], Reverse: false, SkipEmpty: false, DisableInteractions: false, PassTurns: true, TurnColor: "" },
  SnapPoints: snaps, ComponentTags: { labels: tags.map((t) => ({ displayed: t, normalized: t })) },
  DecalPallet: [], TabStates: {}, MusicPlayer: {}, ObjectStates: objects,
};

// ---------------------------------------------------------------- checks before anything is written
const problems = [];
for (const f of used) if (!existsSync(resolve(ART, f))) problems.push(`missing art: ${f}`);
const tmp = resolve(ART, "_check.lua");
writeFileSync(tmp, lua);
try { execFileSync("luac", ["-p", tmp], { stdio: ["ignore", "ignore", "pipe"] }); } catch (e) { problems.push(`Lua does not parse: ${e.stderr ?? e.message}`); }
unlinkSync(tmp);
// every UI id the script touches must exist, and every handler must be defined
{
  writeFileSync(resolve(ART, "_check.xml"), `<Root>${xml}</Root>`);
  try { execFileSync("xmllint", ["--noout", resolve(ART, "_check.xml")], { stdio: ["ignore", "ignore", "pipe"] }); } catch (e) { problems.push(`UI is not well-formed: ${e.stderr ?? e.message}`); }
  unlinkSync(resolve(ART, "_check.xml"));
  const ids = new Set([...xml.matchAll(/ id="([^"]+)"/g)].map((m) => m[1]));
  if (ids.size !== [...xml.matchAll(/ id="([^"]+)"/g)].length) problems.push("duplicate UI id");
  const src = ["panel", "stock", "turns", "auction", "harvest", "robber", "undo", "tts"].map((f) => readFileSync(resolve(ROOT, `tools/${f}.lua`), "utf8")).join("\n");
  for (const [, id, rest] of src.matchAll(/\b(?:txt|btn|att|UI\.setAttribute|UI\.setValue)\("([a-z]+_?[a-z_]*)"(\s*\.\.)?/g))
    if (rest ? ![...ids].some((x) => x.startsWith(id)) : !ids.has(id)) problems.push(`no UI element ${id}`);
  for (const [, fn] of xml.matchAll(/(?:onClick|onValueChanged)="(\w+)"/g)) if (!src.includes(`function ${fn}(`)) problems.push(`no UI handler ${fn}`);
  for (const m of lua.matchAll(/^function\s+(\w+)\s*\(/gm)) if (lua.split(new RegExp(`^function ${m[1]}\\(`, "m")).length > 2) problems.push(`Lua function defined twice: ${m[1]}`);
}
// a face-up deck's LAST card is its top one, and the president's certificate is always bought first
for (const o of objects.filter((o) => o.GMNotes.startsWith("deck:certs:")))
  if (!o.ContainedObjects.at(-1).Nickname.includes("president")) problems.push(`president is not on top: ${o.GMNotes}`);
// flat things must not overlap each other, and must sit on the felt (measured half-width 26.25)
const CARD_W = CARD.w, CARD_D = CARD.d; // measured in game at CARD_SCALE, against the stock market cells
const foot = objects.flatMap((o) => {
  const t = o.Transform, s = (w, d) => [{ k: o.GMNotes, x0: t.posX - w / 2, x1: t.posX + w / 2, z0: t.posZ - d / 2, z1: t.posZ + d / 2 }];
  if (o.GMNotes.startsWith("charter:")) return s(CH_W, CH_D);
  if (o.Name === "Custom_Tile") { const m = [sharesMat, stockMat, goodsMat, revenueMat, ...seatMats].find((q) => q.k === o.GMNotes); return s(m.w, m.d); }
  if (o.GMNotes.startsWith("deck:certs:")) return []; // they lie on the stock market; checked below
  if (o.Name === "Deck" || o.Name === "Card") return s(CARD_W, CARD_D);
  if (o.Name === "Infinite_Bag") return s(1.8, 1.8);
  if (o.GMNotes === "new game plate") return s(2.6, 2.6);
  if (o.GMNotes === "bank plate") return s(2.4, 1.4);
  return [];
});
// the island and its frame, as a box (the frame reaches FRAME past the outermost corners)
foot.push({ k: "island", x0: IS.x - 2.5 * Math.sqrt(3) * EDGE - FRAME, x1: IS.x + 2.5 * Math.sqrt(3) * EDGE + FRAME, z0: IS.z - 4 * EDGE - FRAME, z1: IS.z + 4 * EDGE + FRAME });
foot.push({ k: "flip plate", x0: flipAt.x - 2.5, x1: flipAt.x + 2.5, z0: flipAt.z - 0.35, z1: flipAt.z + 0.35 });
// the bandit waits in the corner beside the island's slanted edge: clear of the frame's true outline (the island's
// hull grown by FRAME), not of the box round it
{
  const pts = corners.map(spot), hull = [];
  for (const p of [...pts].sort((a, b) => a.x - b.x || a.z - b.z)) hull.push(p); // monotone chain
  const cross = (o, a, b) => (a.x - o.x) * (b.z - o.z) - (a.z - o.z) * (b.x - o.x);
  const half = (list) => { const h = []; for (const p of list) { while (h.length >= 2 && cross(h.at(-2), h.at(-1), p) <= 0) h.pop(); h.push(p); } h.pop(); return h; };
  const ring = [...half(hull), ...half([...hull].reverse())];
  const r = ROBBER_HOME, segDist = (a, b) => { const dx = b.x - a.x, dz = b.z - a.z, k = Math.max(0, Math.min(1, ((r.x - a.x) * dx + (r.z - a.z) * dz) / (dx * dx + dz * dz))); return Math.hypot(r.x - a.x - k * dx, r.z - a.z - k * dz); };
  const inside = ring.every((a, i) => cross(a, ring[(i + 1) % ring.length], r) >= 0);
  const d = Math.min(...ring.map((a, i) => segDist(a, ring[(i + 1) % ring.length])));
  if (inside || d < FRAME + 0.6) problems.push(`the bandit's home is on the island or its frame (${d.toFixed(2)} from the coast)`);
}
for (const a of foot.filter((f) => f.z0 < SHELF.z - SHELF.d / 2)) if (Math.max(Math.abs(a.x0), Math.abs(a.x1), Math.abs(a.z0), Math.abs(a.z1)) > 26.25) problems.push(`off the felt: ${a.k} x ${a.x0.toFixed(1)}..${a.x1.toFixed(1)} z ${a.z0.toFixed(1)}..${a.z1.toFixed(1)}`);
foot.forEach((a, i) => foot.slice(i + 1).forEach((b) => {
  if (a.x0 < b.x1 - 0.01 && b.x0 < a.x1 - 0.01 && a.z0 < b.z1 - 0.01 && b.z0 < a.z1 - 0.01) problems.push(`overlap: ${a.k} / ${b.k}`);
}));
// a road must clear the whole top of any settlement at its end, and markers must fit on a settlement, apart
for (const [k, d] of Object.entries(SITE)) {
  if (ROAD.len / 2 + d / 2 > EDGE / 2) problems.push(`road overlaps a ${k}: ${(ROAD.len / 2 + d / 2).toFixed(2)} > ${EDGE / 2}`);
  L.wells[k].forEach(([x, y], i) => {
    if (Math.hypot(x, y) * d + MARKER / 2 > d / 2) problems.push(`a marker hangs over the edge of a ${k}`);
    for (const [u, w] of L.wells[k].slice(i + 1)) if (Math.hypot(x - u, y - w) * d < MARKER) problems.push(`markers overlap on a ${k}`);
  });
}
for (const [k, s, spots] of [["harvester", SMALL, HARV_SLOTS]]) {
  const w = 2.45 * (s / CARD_SCALE), d = 1.63 * (s / CARD_SCALE);
  spots.forEach((a, i) => {
    if (Math.abs(a.x) + w / 2 > CH_W / 2 || Math.abs(a.z) + d / 2 > CH_D / 2) problems.push(`a ${k} hangs off its charter`);
    for (const b of spots.slice(i + 1)) if (Math.abs(a.x - b.x) < w && Math.abs(a.z - b.z) < d) problems.push(`${k}s overlap on a charter`);
  });
}
for (const spots of [ipoSpots, poolSpots, [...ipoSpots, ...poolSpots]]) spots.forEach((p, i) => spots.slice(i + 1).forEach((q) => { if (Math.abs(p.z - q.z) < CARD_D + 0.1 && Math.abs(p.x - q.x) < CARD_W + 0.1) problems.push("IPO or pool certificates overlap"); }));
if (problems.length) { console.error(`NOT WRITTEN. ${problems.length} problem(s):\n  ${problems.slice(0, 25).join("\n  ")}`); process.exit(1); }

rmSync(LIVE, { recursive: true, force: true });
mkdirSync(LIVE, { recursive: true });
for (const [f, h] of hashed) copyFileSync(resolve(ART, f), resolve(LIVE, h));
const outName = arg("out") ?? "18colonizers", online = outName.endsWith("-online");
const out = resolve(ROOT, `print/tts/${outName}.json`);
writeFileSync(out, JSON.stringify(save, null, 1));
console.log(`wrote ${out}: ${objects.length} objects, ${snaps.length} snap points, ${used.size} art files, art from ${BASE}`);
if (process.argv.includes("--install")) {
  const dest = resolve(homedir(), `Library/Tabletop Simulator/Saves/18Colonizers${online ? " online" : ""}.json`);
  // A save TTS has written over (it fills in VersionNumber and Date) may hold a game in progress: keep it unless --force.
  if (existsSync(dest) && !process.argv.includes("--force")) {
    const old = JSON.parse(readFileSync(dest, "utf8"));
    if (old.VersionNumber || old.Date) {
      console.error(`NOT INSTALLED: TTS has saved over ${dest} (a game may be in it). Move it aside, or pass --force to replace it.`);
      process.exit(1);
    }
  }
  copyFileSync(out, dest);
  console.log(`installed: ${dest}`);
}
