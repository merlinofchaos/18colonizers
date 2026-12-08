// The player's panel on the replay page (engine/play.py): the question waiting for you and the controls to answer it.
// It is built from the engine's own list of legal actions; anything that list can't hold (a deal, a hand-picked
// harvest) goes in the JSON box. The rules check every answer, so a refused one says why.
(function () {
  const css = `#pp{position:fixed;right:12px;top:12px;width:440px;max-height:calc(100vh - 24px);overflow:auto;z-index:50;
    background:var(--card,#fff);border:2px solid #2f5d8a;border-radius:8px;padding:12px 14px;font:14px system-ui,sans-serif;
    box-shadow:0 6px 24px rgba(0,0,0,.18)}
  #pp h3{margin:0 0 6px;font-size:16px}#pp .err{background:#fbe3e0;color:#8a1c12;padding:6px 8px;border-radius:4px;margin:6px 0;white-space:pre-wrap}
  #pp .q{white-space:pre-wrap;font-size:13px;line-height:1.35;max-height:260px;overflow:auto;background:rgba(0,0,0,.04);padding:6px 8px;border-radius:4px}
  #pp .grp{border-top:1px solid rgba(0,0,0,.12);padding:6px 0}#pp .grp b{display:inline-block;min-width:90px}
  #pp select,#pp input,#pp textarea{font:13px ui-monospace,monospace;max-width:100%}#pp select{width:100%;margin:3px 0}
  #pp .f{display:flex;gap:6px;align-items:center;margin:2px 0}#pp .f label{min-width:70px;color:#555}
  #pp button{font:14px system-ui;padding:4px 12px;margin-top:4px;cursor:pointer}#pp .send{background:#2f5d8a;color:#fff;border:0;border-radius:4px}
  #pp .dim{color:#777;font-size:12px}#pp textarea{width:100%;height:90px}#pp details{margin:6px 0}
  #pp.min{width:auto}#pp.min .body{display:none}`;
  const st = document.createElement("style"); st.textContent = css; document.head.appendChild(st);
  const P = document.createElement("div"); P.id = "pp"; document.body.appendChild(P);
  const esc = s => String(s).replace(/[&<>"]/g, c => ({"&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;"}[c]));
  const NAMES = (typeof D !== "undefined" && D.seats) ? D.seats : [];
  const TEMPLATES = {
    operate: [
      ['A deal with another company', '{"do":"deal","with":"CC","give":{"brick":1},"take":{},"pay":-30,"say":"1 brick for $30"}'],
      ['Harvest, chosen by hand', '{"do":"harvest","visits":[[0,"c12",[3,4],[]]]}'],
      ['Harvest the best by price', '{"do":"harvest"}'],
      ['Buy a harvester from a company', '{"do":"buy_harvester","with":"CC","phase":3,"price":100}'],
    ],
  };
  let last = "", busy = false;

  function fields(a) {   // the editable parts of one legal action
    return Object.entries(a).filter(([k]) => k !== "do").map(([k, v]) => {
      const t = typeof v === "number" ? "number" : "text";
      const val = typeof v === "object" ? JSON.stringify(v) : v;
      return `<div class="f"><label>${esc(k)}</label><input data-k="${esc(k)}" data-t="${typeof v === "object" ? "json" : t}" type="${t}" value="${esc(val)}"></div>`;
    }).join("");
  }
  function label(a) { const o = {...a}; delete o.do; const s = JSON.stringify(o); return s === "{}" ? a.do : s.replace(/[{}"]/g, "").replace(/,/g, ", "); }

  function render(me) {
    if (me.over) { P.innerHTML = `<h3>The game is over</h3><div class="dim">${esc(me.out || "")}</div>`; return; }
    if (!me.ask) {
      const w = me.waiting;
      const html = `<h3>Waiting</h3><div>${w ? `Seat ${w.seat} (${esc(NAMES[w.seat] || "")}) is deciding: ${esc(w.kind)}` : "…"}</div>
        ${me.out ? `<div class="err">${esc(me.out)}</div>` : ""}<div class="dim">The board updates as they play. Your turn will show here.</div>`;
      if (html !== last) { P.innerHTML = html; last = html; }
      return;
    }
    const k = me.ask, key = JSON.stringify([k.kind, k.text, k.error]);
    if (key === last) return;
    last = key;
    const groups = {};
    (k.legal || []).forEach(a => (groups[a.do] = groups[a.do] || []).push(a));
    const g = Object.entries(groups).map(([d, list], i) => `<div class="grp" data-g="${i}"><b>${esc(d)}</b>
        ${list.length > 1 ? `<select data-sel="${i}">${list.map((a, j) => `<option value="${j}">${esc(label(a))}</option>`).join("")}</select>` : `<span class="dim">${esc(label(list[0]) === d ? "" : label(list[0]))}</span>`}
        <div class="fl" data-fl="${i}">${fields(list[0])}</div><button class="send" data-send="${i}">Send ${esc(d)}</button></div>`).join("");
    const tpl = (TEMPLATES[k.kind] || []).map(([n, j]) => `<option value='${esc(j)}'>${esc(n)}</option>`).join("");
    P.innerHTML = `<h3>Your turn: ${esc(k.kind)}${k.question && k.question.co ? " · " + esc(k.question.co) : ""}</h3>
      ${k.error ? `<div class="err">Refused: ${esc(k.error)}</div>` : ""}
      <div class="q">${esc(k.text)}</div>
      <details><summary>Your view of the table</summary><div class="q">${esc(k.table)}</div></details>
      ${k.news && k.news.length ? `<details><summary>Since your last turn (${k.news.length})</summary><div class="q">${esc(k.news.join("\n"))}</div></details>` : ""}
      <div class="f"><label>Say</label><input id="ppsay" type="text" placeholder="optional: said to the table with your action" style="flex:1"></div>
      ${g}
      <div class="grp"><b>JSON</b> <span class="dim">any action, or a list of them</span>
        ${tpl ? `<select id="pptpl"><option value="">templates…</option>${tpl}</select>` : ""}
        <textarea id="ppjson" placeholder='{"do":"pass"}'></textarea><button class="send" id="ppjsend">Send JSON</button></div>`;
    Object.entries(groups).forEach(([d, list], i) => {
      const sel = P.querySelector(`[data-sel="${i}"]`);
      if (sel) sel.onchange = () => { P.querySelector(`[data-fl="${i}"]`).innerHTML = fields(list[+sel.value]); };
      P.querySelector(`[data-send="${i}"]`).onclick = () => {
        const a = {...list[sel ? +sel.value : 0]};
        P.querySelectorAll(`[data-fl="${i}"] input`).forEach(inp => {
          const t = inp.dataset.t, v = inp.value;
          a[inp.dataset.k] = t === "number" ? Number(v) : t === "json" ? JSON.parse(v) : v;
        });
        send(a);
      };
    });
    const tp = P.querySelector("#pptpl");
    if (tp) tp.onchange = () => { if (tp.value) P.querySelector("#ppjson").value = tp.value; };
    P.querySelector("#ppjsend").onclick = () => {
      let a;
      try { a = JSON.parse(P.querySelector("#ppjson").value); } catch (e) { alert("That isn't JSON: " + e.message); return; }
      send(a, true);
    };
  }

  async function send(a, raw) {
    if (busy) return;
    const say = (P.querySelector("#ppsay") || {}).value;
    if (say && !raw && !Array.isArray(a)) a.say = say;
    busy = true;
    try {
      const r = await (await fetch("/act", {method: "POST", body: JSON.stringify(a)})).json();
      if (!r.ok) alert(r.error);
      last = "";
    } finally { busy = false; }
    poll();
  }

  async function poll() {
    try { render(await (await fetch("/me")).json()); } catch (e) { P.innerHTML = `<h3>No connection</h3><div class="dim">Is play.py still running?</div>`; last = ""; }
  }
  poll();
  setInterval(poll, 2000);
})();
