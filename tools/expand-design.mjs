// Expand a .dc.html artboard into plain HTML (run renderVals, unroll <sc-for>, fill {{holes}}),
// then add a probe that reports the root's size and how far its content reaches.
import { readFileSync, writeFileSync } from "node:fs";
const [src, out] = process.argv.slice(2);
let t = readFileSync(src, "utf8");
const script = t.match(/<script type="text\/x-dc"[^>]*data-props='([^']*)'>([\s\S]*?)<\/script>/);
let props = {};
try { const p = JSON.parse(script[1].replace(/&#39;/g, "'").replace(/&amp;/g, "&")); for (const [k, v] of Object.entries(p)) if (v && "default" in v) props[k] = v.default; } catch {}
class DCLogic { constructor() { this.props = props; this.state = {}; } setState() {} }
const vals = new Function("DCLogic", script[2] + "\nreturn new Component().renderVals();")(DCLogic);
t = t.replace(script[0], "").replace('<script src="./support.js"></script>', "");
const look = (path, scope) => path.trim().split(".").reduce((o, k) => (o == null ? undefined : o[k]), scope);
function fill(s, scope) { return s.replace(/\{\{\s*([\w$.]+)\s*\}\}/g, (_, p) => { const v = look(p, scope); return v == null ? "" : String(v); }); }
function expand(s, scope) {
  let outS = "", i = 0;
  while (true) {
    const a = s.indexOf("<sc-for", i);
    if (a < 0) { outS += fill(s.slice(i), scope); break; }
    outS += fill(s.slice(i, a), scope);
    const open = s.slice(a, s.indexOf(">", a) + 1);
    let depth = 1, j = a + open.length;
    while (depth) {
      const n = s.indexOf("<sc-for", j), c = s.indexOf("</sc-for>", j);
      if (n >= 0 && n < c) { depth++; j = n + 7; } else { depth--; j = c + 9; }
    }
    const body = s.slice(a + open.length, j - 9);
    const list = look(open.match(/list="\{\{\s*([\w$.]+)\s*\}\}"/)[1], scope) || [];
    const as = open.match(/as="(\w+)"/)[1];
    list.forEach((item, k) => { outS += expand(body, { ...scope, [as]: item, $index: k }); });
    i = j;
  }
  return outS;
}
t = expand(t, vals).replace(/<\/?(x-dc|helmet)>/g, "");
t = t.replace("</body>", `<script>window.onload=()=>setTimeout(()=>{const r=document.querySelector('body > div');let b=0;r.querySelectorAll('*').forEach(e=>{const q=e.getBoundingClientRect();if(q.width&&q.height)b=Math.max(b,q.bottom-r.getBoundingClientRect().top)});document.title='ROOT '+r.offsetWidth+'x'+r.offsetHeight+' CONTENT '+Math.round(b)+' SCROLL '+r.scrollHeight+'x'+r.scrollWidth},2500)</script></body>`);
writeFileSync(out, t);
