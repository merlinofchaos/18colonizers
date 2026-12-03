// The print-and-play look, shared by the TTS art (gen-art.mjs) and the print files (gen-print.mjs):
// chart paper, one ink, flat color, and three OFL fonts kept in tools/fonts so nothing needs the network.
import { existsSync } from "node:fs";
import { resolve } from "node:path";
import { ROOT, harvesters } from "./lib.mjs";

export const K = { paper: "#F5F2EA", face: "#FBFAF6", ink: "#1E2226", sea: "#2D5F7E", rule: "#A49E8E", quiet: "#5A5850", light: "#D8D2C3" };
export const PHASE = { yellow: "#F2D14A", green: "#6BB36B", brown: "#B07A4F" };
export const PHASE_INK = { yellow: K.ink, green: K.ink, brown: "#FFFFFF" };
export const PHASE_EDGE = { yellow: "#A88A14", green: "#3E7A3E", brown: "#7A5032" }; // a darker rim for phase-colored boxes
// a company color that shows on paper (the pale and bright ones darkened)
export const EDGE = (c) => ({ HH: "#B8920E", AS: "#D46E10", LP: "#8A8577", FH: "#14A874" })[c.id] ?? c.color;

export const FONTS = resolve(ROOT, "tools/fonts");
const FACES = [["Libre Caslon Display", "LibreCaslonDisplay-Regular", 400],
  ...[[400, "Regular"], [500, "Medium"], [600, "SemiBold"], [700, "Bold"]].map(([w, n]) => ["Barlow", `Barlow-${n}`, w]),
  ...[[500, "Medium"], [600, "SemiBold"], [700, "Bold"]].map(([w, n]) => ["Barlow Semi Condensed", `BarlowSemiCondensed-${n}`, w]),
  // the cover: variable fonts, so one file covers every weight
  ["Playfair Display", "PlayfairDisplay-Variable", "400 900"], ["Playfair Display", "PlayfairDisplay-Italic-Variable", "400 900", "italic"]];
for (const [, f] of FACES) if (!existsSync(resolve(FONTS, `${f}.ttf`))) throw new Error(`missing font tools/fonts/${f}.ttf`);

// @font-face rules; base is where the page finds tools/fonts (a file:// URL, or a path relative to the page)
export const fontFaces = (base = `file://${FONTS}`) =>
  FACES.map(([fam, f, w, style = "normal"]) => `@font-face{font-family:"${fam}";src:url("${base}/${f}.ttf") format("truetype");font-weight:${w};font-style:${style}}`).join("");

// .cas: names and titles. .sc: numbers and labels. .cap: spaced capitals. Plain text is Barlow.
export const BASE_CSS = `*{box-sizing:border-box;margin:0}
  .cas{font-family:"Libre Caslon Display",serif;font-weight:400}.sc{font-family:"Barlow Semi Condensed",sans-serif;font-weight:700}.cap{text-transform:uppercase;letter-spacing:.12em}
  .abs{position:absolute}.ctr{display:flex;align-items:center;justify-content:center}`;

// ---- game text shared by the TTS art and the print files ----
// when a private's ability can be used: [band text, phase color]
export const usable = (p) => (p.from >= 5 ? ["From brown", "brown"] : p.from >= 3 ? ["From green", "green"] : ["Any phase", "yellow"]);
export const closes = harvesters.find((h) => h.closesPrivates).phase; // privates stop paying
export const rustsIn = (h) => harvesters.find((x) => x.rusts === h.phase)?.phase; // undefined: never rusts
// the builds, in order: [name, recipe, when]
export const BUILDS = [["1 or 2 roads", "road", ""], ["Village", "village", ""], ["Village to town", "town", "from green"], ["Town to city", "city", "from brown"]];
// a company's operating turn: [bold word, the rest] (the rest starting with "," or ":" follows without a space)
export const TURN_STEPS = [["Trade", "with the market and companies"], ["Build", ", once"], ["Harvest", ""], ["Sell", "any or all harvested goods"], ["Pay", "or withhold"], ["Buy harvesters", "(forced if none)"], ["Storage", ": return goods over the limit"]];
export const turnStep = ([b, t]) => `<b>${b}</b>${t && !/^[,:]/.test(t) ? " " : ""}${t}`;
