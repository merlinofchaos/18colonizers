// The design canvas (design/*.dc.html) as plain HTML, for the print files (gen-boards.mjs) and the mod's
// boards (gen-art.mjs), so the canvas stays the one source of each board's look.
import { execFileSync } from "node:child_process";
import { readFileSync, writeFileSync, rmSync } from "node:fs";
import { resolve } from "node:path";
import { ROOT } from "./lib.mjs";
import { fontFaces } from "./artkit.mjs";

export const CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome";

// an artboard as plain HTML: the expander runs its data and unrolls its repeats; keep the root element only
export function artboard(name) {
  const tmp = resolve(ROOT, `design/_expand-${name}.html`);
  execFileSync("node", [resolve(ROOT, "tools/expand-design.mjs"), resolve(ROOT, `design/${name}.dc.html`), tmp]);
  const t = readFileSync(tmp, "utf8");
  rmSync(tmp);
  // the root starts at the first <div> of the body (the artboard's own <style> and font links come before it)
  const from = t.indexOf("<div", t.indexOf("<body>")), body = t.slice(from, t.indexOf("<script>window.onload")).trim();
  const size = /^<div style="width: (\d+)px; height: (\d+)px/.exec(body);
  if (!size) throw new Error(`${name}: the artboard's root has no px size`);
  return { name, html: body, w: +size[1], h: +size[2] };
}

const page = (board, extra = "") => `<!doctype html><html><head><meta charset="utf-8"><style>${fontFaces()}body{margin:0;overflow:hidden}</style></head><body>${board.html}${extra}</body></html>`;

// A PNG of the board at `scale` pixels per design pixel.
export function shootBoard(board, out, scale) {
  const tmp = `${out}.html`;
  writeFileSync(tmp, page(board));
  execFileSync(CHROME, ["--headless", "--disable-gpu", "--hide-scrollbars", `--force-device-scale-factor=${scale}`, "--virtual-time-budget=4000",
    `--window-size=${board.w},${board.h}`, `--screenshot=${out}`, `file://${tmp}`], { stdio: "ignore" });
  rmSync(tmp);
  const b = readFileSync(out);
  if (b.readUInt32BE(16) !== board.w * scale || b.readUInt32BE(20) !== board.h * scale) throw new Error(`${board.name}: the PNG is the wrong size`);
}

// Every element marked data-spot="kind", in document order: its center and size as fractions of the board,
// and its text. Measured in the browser, with our fonts.
export function measureSpots(board) {
  const tmp = resolve(ROOT, `design/_spots-${board.name}.html`);
  // measured once the fonts have loaded: text widths move things (the round track sits beside its note)
  writeFileSync(tmp, page(board, `<pre id="o"></pre><script>document.fonts.ready.then(() => {
    const r = document.body.firstElementChild.getBoundingClientRect(), out = {};
    document.querySelectorAll("[data-spot]").forEach((e) => {
      const q = e.getBoundingClientRect(), k = e.dataset.spot;
      (out[k] ??= []).push({ fx: (q.left + q.width / 2 - r.left) / r.width, fy: (q.top + q.height / 2 - r.top) / r.height,
        fw: q.width / r.width, fh: q.height / r.height, text: e.textContent.trim().replace(/\\s+/g, " ") });
    });
    document.getElementById("o").textContent = JSON.stringify(out); });</script>`));
  const dom = execFileSync(CHROME, ["--headless", "--disable-gpu", "--virtual-time-budget=4000", `--window-size=${board.w},${board.h}`, "--dump-dom", `file://${tmp}`],
    { encoding: "utf8", stdio: ["ignore", "pipe", "ignore"] });
  rmSync(tmp);
  return JSON.parse(/<pre id="o">([^<]*)</.exec(dom)[1].replace(/&amp;/g, "&").replace(/&lt;/g, "<").replace(/&gt;/g, ">"));
}
