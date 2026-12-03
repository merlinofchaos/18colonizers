#!/usr/bin/env node
// gen-rulebook.mjs: build the 18Colonizers rulebook. Ported from 18Dragon's pipeline (its C54).
//
//   node tools/gen-rulebook.mjs            # rulebook/rulebook.{html,pdf,epub}
//   node tools/gen-rulebook.mjs --no-pdf   # skip the (slow) PDF step
//
// PIPELINE: rulebook/rulebook.md
//   -> pandoc -> HTML body + table of contents -> book template (Paged.js + book.css) -> rulebook.html
//   -> headless Chrome over CDP, after Paged.js finishes -> rulebook.pdf (US Letter, 2 columns)
//   -> pandoc (+ epub.css) -> rulebook.epub
// PREREQS: pandoc (brew install pandoc), Google Chrome. Paged.js is vendored at tools/vendor/.
//
// AUTHORING CONVENTIONS (the contract the writer and editors work to):
//   Rule numbers   a numbered rule is a paragraph or list item starting with its number in bold:
//                  **5.3.2** A company that ... Numbers are section.subsection.rule.
//   Terms          [Pool shares]{.term} marks a defined term where it is defined or used in a rule.
//                  The index is built from these: each term, with the rule numbers it appears in.
//   Callouts       ::: example / ::: variant / ::: note  (examples and notes never add rules)
//   Figures        ![Caption](figures/name.png) for a finished image (paths relative to rulebook/), or
//                  ::: figure-todo  with a description of the image still to be made.
//   Index          <!-- @index --> where the generated rules index goes.
import { execFileSync } from "node:child_process";
import { readFileSync, writeFileSync, existsSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { dirname, resolve } from "node:path";
import { fontFaces } from "./artkit.mjs";

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const p = (...s) => resolve(ROOT, ...s);
const DIR = p("rulebook"), SRC = p("rulebook/rulebook.md");
const noPdf = process.argv.includes("--no-pdf");
const TITLE = "18Colonizers", SUBTITLE = "Robber Barons of the South Seas", DESIGNER = "E. Halsey Miles";

// ---- the rules index: every [term]{.term}, with the rule numbers it appears under
function buildIndex(md) {
  const terms = new Map();
  let rule = null;
  for (const line of md.split("\n")) {
    const m = /^\s*(?:[-*]\s+|\d+\.\s+)?\*\*(\d+(?:\.\d+)+)\*\*/.exec(line);
    if (m) rule = m[1];
    else if (/^#/.test(line)) rule = null;
    for (const t of line.matchAll(/\[([^\]]+)\]\{\.term\}/g)) {
      const key = t[1].toLowerCase();
      if (!terms.has(key)) terms.set(key, { name: t[1], rules: new Set() });
      if (rule) terms.get(key).rules.add(rule);
    }
  }
  const cmp = (a, b) => { const x = a.split(".").map(Number), y = b.split(".").map(Number); for (let i = 0; i < Math.max(x.length, y.length); i++) if ((x[i] ?? -1) !== (y[i] ?? -1)) return (x[i] ?? -1) - (y[i] ?? -1); return 0; };
  const items = [...terms.values()].sort((a, b) => a.name.localeCompare(b.name, "en", { sensitivity: "base" }))
    .map((t) => `<li>${t.name} <span class="n">${[...t.rules].sort(cmp).join(", ") || "&ndash;"}</span></li>`);
  return `<div class="rb-index"><ul>\n${items.join("\n")}\n</ul></div>`;
}

// The cover: the full-bleed painting (rulebook/cover-art.webp, 9:16, cropped to Letter: about 330 px off the top and
// 366 off the bottom, keeping the men's feet and the cranes) with the title in the sky. A plain title page without it.
const COVER = p("rulebook/cover-art.webp");
function coverHtml() {
  if (!existsSync(COVER)) return `<div class="rb-title"><p class="t">${TITLE}</p><p class="s">${SUBTITLE}</p><p class="m">Rulebook · ${DESIGNER}</p></div>`;
  const uri = `data:image/webp;base64,${readFileSync(COVER).toString("base64")}`;
  return `<section class="rb-cover"><img class="art" src="${uri}" alt=""><div class="plate"><p class="t">${TITLE}</p><p class="s">${SUBTITLE}</p></div><p class="m">Rulebook · ${DESIGNER}</p></section>`;
}

const md = readFileSync(SRC, "utf8");
const index = buildIndex(md);
// A term with letters after it ([company]{.term}s, [share]{.term}'s) is one word: bold it whole, and spell the plural
// properly (company + s = companies). The index has already been built from the bare terms.
const plural = (w) => (/[^aeiou]y$/.test(w) ? w.slice(0, -1) + "ies" : /(s|x|z|ch|sh)$/.test(w) ? w + "es" : w + "s");
const whole = (s) => s.replace(/\[([^\]]+)\]\{\.term\}(['’]s|s)\b/g, (_, w, end) => `[${end === "s" && !/^(pay)$/i.test(w) ? plural(w) : w + end}]{.term}`);
const source = whole(md).replace("<!-- @index -->", `\`\`\`{=html}\n${index}\n\`\`\``);

// 1. markdown -> HTML fragment (TOC + body)
const frag = execFileSync("pandoc", ["-", "--toc", "--toc-depth=3", "-f", "markdown", "-t", "html5", "-s",
  "--template", p("tools/rulebook/fragment.html"), "--resource-path", DIR], { encoding: "utf8", input: source });
const navEnd = frag.indexOf("</nav>");
const toc = navEnd >= 0 ? frag.slice(0, navEnd + 6) : "";
const bodyHtml = navEnd >= 0 ? frag.slice(navEnd + 6) : frag;
const css = fontFaces() + readFileSync(p("tools/rulebook/book.css"), "utf8");
const html = `<!doctype html><html lang="en"><head><meta charset="utf-8">
<title>${TITLE} · Rulebook</title>
<style>${css}</style>
</head><body>
${coverHtml()}
${toc}
<main class="flow">
${bodyHtml}
</main>
<script>window.PagedConfig = { auto: true, after: () => { window.__pagedDone = true; } };</script>
<script src="../tools/vendor/paged.polyfill.js"></script>
</body></html>`;
writeFileSync(p("rulebook/rulebook.html"), html);
console.log("wrote rulebook/rulebook.html");

// 2. HTML -> PDF, waiting for Paged.js to finish paginating
if (!noPdf) {
  const { printToPdf } = await import("./rulebook/print-cdp.mjs");
  await printToPdf(`file://${p("rulebook/rulebook.html")}`, p("rulebook/rulebook.pdf"));
  const pages = (execFileSync("pdfinfo", [p("rulebook/rulebook.pdf")], { encoding: "utf8" }).match(/^Pages:\s+(\d+)/m) || [])[1];
  console.log(`wrote rulebook/rulebook.pdf (${pages} pages)`);
}

// 3. markdown -> EPUB
execFileSync("pandoc", ["-", "-o", p("rulebook/rulebook.epub"), "-f", "markdown", "--toc", "--toc-depth=3",
  "--css", p("tools/rulebook/epub.css"), "--resource-path", DIR, ...(existsSync(COVER) ? ["--epub-cover-image", COVER] : []), "--metadata", `title=${TITLE} · Rulebook`], { input: source });
console.log("wrote rulebook/rulebook.epub");
