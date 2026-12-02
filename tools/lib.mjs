// Shared: paths, data masters, island geometry, placeholder icons.
import { readFileSync } from "node:fs";
import { dirname, resolve } from "node:path";
import { fileURLToPath } from "node:url";

export const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), "..");
export const ART = resolve(ROOT, "print/tts/art");
const load = (n) => JSON.parse(readFileSync(resolve(ROOT, `data/${n}.json`), "utf8"));
export const companies = load("companies").companies;
export const harvesters = load("harvesters").harvesters;
for (const h of harvesters)
  for (const f of h.faces)
    if (f.split("+").reduce((a, n) => a + Number(n), 0) !== h.phase)
      throw new Error(`harvester ${f} does not add up to its phase, ${h.phase}`);
export const privates = load("privates").privates;
export const goodsData = load("goods");
export const goods = goodsData.goods;
export const market = load("market");
export const island = load("island");
// Settlements taper: wide on top for the marker spots, narrow at the base so roads can run close to the corner.
export const SITE = { village: 0.54, town: 0.76, city: 0.8 }; // top diameter: what the markers need, so roads can be long
export const SITE_BASE = 0.4, SITE_H = 0.3;                    // base diameter, height
export const MARKER = 0.34;                                    // company marker diameter
export const ROAD = { len: 0.78, wid: 0.3, h: 0.1 };
export const SEATS = [["Red", "#da1917"], ["Blue", "#1e87ff"], ["Green", "#31b32b"], ["Yellow", "#e6e42b"], ["Purple", "#a020f0"]];
export const SEAT = { w: 10.2, d: 20.4 }; // one player's area, in table units

// ---- cards and charters: shared by gen-art (which draws the spaces) and gen-tts (which places things on them) ----
export const CARD = { scale: 0.55, w: 2.45, d: 1.63 };         // a full-size card in table units, measured in game
export const SMALL = 0.27, TINY = 0.19;                        // card scales for harvesters and privates on a charter
// on a charter, measured from its centre in table units (+z is up the art)
export const HARV_SLOTS = [[-1.98, -0.12], [-0.72, -0.12], [-1.98, -0.97], [-0.72, -0.97]].map(([x, z]) => ({ x, z }));
export const PRIV_SLOTS = [0.46, 1.33, 2.2].map((x) => ({ x, z: -1.1 }));
// the charter art in pixels: marker circles, goods counters (their buttons), and the start tokens (fractions)
export const CHARTER = { w: 1200, h: 800, d: 3.6, markers: { x0: 677, dx: 134, y: 505 }, goods: { x0: 676, dx: 110, y: 290 }, tokens: { price: 0.1, par: 0.23, fy: 0.68 } };
// the print design's goods colours (they match the wooden cubes); data/goods.json keeps the engine's own
export const GOODS_ART = {
  brick: { color: "#A8452F", ink: "#FFFFFF" }, lumber: { color: "#2F6B3A", ink: "#FFFFFF" }, meat: { color: "#D98C9A", ink: "#3F1520" },
  bread: { color: "#D9A441", ink: "#33240A" }, iron: { color: "#3D4249", ink: "#FFFFFF" },
};

// ---- island geometry, in hex-edge units, pointy-top, origin at the centre, +y up the table ----
const S3 = Math.sqrt(3);
export const hexes = [];
island.rows.forEach((w, r) => {
  for (let i = 0; i < w; i++)
    hexes.push({ x: (i - (w - 1) / 2) * S3, y: ((island.rows.length - 1) / 2 - r) * 1.5 });
});
const key = (p) => `${Math.round(p.x * 1000)},${Math.round(p.y * 1000)}`;
const cornersOf = (h) =>
  [0, 1, 2, 3, 4, 5].map((k) => {
    const a = (Math.PI / 180) * (90 - 60 * k);
    return { x: h.x + Math.cos(a), y: h.y + Math.sin(a) };
  });
const C = new Map(), E = new Map();
for (const h of hexes) {
  const cs = cornersOf(h);
  cs.forEach((c, i) => {
    const k = key(c), n = cs[(i + 1) % 6], kn = key(n);
    if (!C.has(k)) C.set(k, { ...c, hexes: 0 });
    C.get(k).hexes++;
    const ek = [k, kn].sort().join("|");
    if (!E.has(ek))
      E.set(ek, { x: (c.x + n.x) / 2, y: (c.y + n.y) / 2, deg: (Math.atan2(n.y - c.y, n.x - c.x) * 180) / Math.PI });
  });
}
export const corners = [...C.values()];
export const edges = [...E.values()];
if (hexes.length === 19 && (corners.length !== 54 || edges.length !== 72))
  throw new Error(`island geometry: ${corners.length} corners, ${edges.length} edges, expected 54 and 72`);

// ---- stock market cells: {row, col, value, par, yellow}; col -1 is bankrupt ----
export const stockCells = [];
market.stock.rows.forEach((line, row) => {
  if (market.stock.bankruptRows.includes(row)) stockCells.push({ row, col: -1, bankrupt: true, value: 0 });
  line.split(" ").forEach((t, col) =>
    stockCells.push({ row, col, value: parseInt(t, 10), par: t.endsWith("p"), yellow: t.endsWith("y") }));
});

// ---- placeholder icons: 24x24 paths, drawn for this project ----
export const ICONS = {
  wave: `<path d="M2 10q5-6 10 0t10 0v4q-5 6-10 0t-10 0z"/>`,
  flame: `<path d="M12 2c1 5 6 7 6 13a6 6 0 0 1-12 0c0-3 2-4 2-7 2 1 3 2 3 4 1-3 1-6 1-10z"/>`,
  sheaf: `<path d="M10 22l1-9-6-6 2-1 4 4V2h2v8l4-4 2 1-6 6 1 9z"/>`,
  fern: `<path d="M11 22V13L5 11l1-2 5 1V7L7 5l1-2 3 1 1-2 1 2 3-1 1 2-4 2v3l5-1 1 2-6 2v9z"/>`,
  fish: `<path d="M2 12c4-7 11-7 15-1l5-4v10l-5-4c-4 6-11 6-15-1z"/>`,
  star: `<path d="M12 2l3 7 7 .6-5.400 4.700L18.300 22 12 17.800 5.700 22l1.700-7.700L2 9.600 9 9z"/>`,
  raven: `<path d="M2 9l6-2c2-3 6-3 8 0l6 6-5 1-2 4-2-2-3 4-1-5c-3-1-4-3-4-5z"/>`,
  anchor: `<path d="M11 2h2v3h3v2h-3v11.900a6 6 0 0 0 5-4.900l-2 0 3-3 3 3h-2a8 8 0 0 1-16 0H2l3-3 3 3H6a6 6 0 0 0 5 4.900V7H8V5h3z"/>`,
  pick: `<path d="M3 6c4-4 12-4 18 0l-1 2c-2-1-4-2-6-2l-8 15-2-1 8-15c-3 0-5 1-8 3z"/>`,
  lantern: `<path d="M9 2h6v3h2v3h-1l1 10H7L8 8H7V5h2zM8 19h8v3H8z"/>`,
  brick: `<path d="M2 5h9v6H2zM13 5h9v6h-9zM2 13h5v6H2zM9 13h8v6H9zM19 13h3v6h-3z"/>`,
  lumber: `<path d="M3 8a3 3 0 0 1 3-3h14v6H6a3 3 0 0 1-3-3zM3 16a3 3 0 0 1 3-3h14v6H6a3 3 0 0 1-3-3z"/>`,
  meat: `<path d="M14 3c5 0 8 4 7 8s-6 7-10 6l-5 5-3-3 5-5C7 8 9 3 14 3z"/>`,
  bread: `<path d="M3 10c0-4 4-6 9-6s9 2 9 6c0 2-1 3-2 3v7H5v-7c-1 0-2-1-2-3z"/>`,
  iron: `<path d="M6 8h12l4 9H2z"/>`,
};
export const icon = (id, fill, size = "1em") =>
  `<svg viewBox="0 0 24 24" style="width:${size};height:${size};fill:${fill};display:block">${ICONS[id]}</svg>`;
