// The XML for the operating and transfer panels. Everything is placed explicitly: TTS's layout groups stretch
// their children in ways 18Dragon spent a long time fighting. Labels are filled in by tools/panel.lua.
const esc = (s) => String(s).replaceAll("&", "&amp;").replaceAll("<", "&lt;").replaceAll('"', "&quot;");
const at = (x, y, w, h) => `rectAlignment="UpperLeft" offsetXY="${x} ${-y}" width="${w}" height="${h}"`;
const text = (id, x, y, w, h, size = 16, extra = "") => // extra may replace a default; an attribute given twice is an XML error
  `<Text id="${id}" ${at(x, y, w, h)} fontSize="${size}"${/ ?color=/.test(extra) ? "" : ' color="#dce8f6"'}${/alignment=/.test(extra) ? "" : ' alignment="MiddleLeft"'} ${extra}></Text>`;
const label = (s, x, y, w, h, size = 14) => `<Text ${at(x, y, w, h)} fontSize="${size}" color="#8fa3b8" alignment="MiddleLeft">${esc(s)}</Text>`;
const button = (id, fn, x, y, w, h, s = "-", size = 15) =>
  `<Button id="${id}" onClick="${fn}" ${at(x, y, w, h)} fontSize="${size}" color="#33506e" textColor="#ffffff">${esc(s)}</Button>`;
const panel = (id, w, h, align, off, inner) =>
  `<Panel id="${id}" active="false" width="${w}" height="${h}" rectAlignment="${align}" offsetXY="${off}" color="#12171dF5" outline="#4a5a6a" outlineSize="2 2" allowDragging="true" returnToOriginalPositionWhenReleased="false">\n${inner.join("\n")}\n</Panel>`;

export function panelXml(goods, companies, harvesters, privates) {
  const op = [];
  op.push(text("op_title", 16, 8, 440, 34, 22, 'fontStyle="Bold"'), button("op_next", "opClick", 460, 10, 120, 30), button("op_close", "opClick", 588, 10, 72, 30, "Close"));
  op.push(text("op_order", 16, 44, 644, 24, 15), text("op_turn", 16, 68, 644, 24, 15));
  op.push(label("Stock", 96, 96, 60, 20), label("Company", 150, 96, 90, 20), label("1. Trade", 236, 96, 120, 20), label("3. Harvest", 448, 96, 90, 20), label("4. Sell harvest", 548, 96, 120, 20));
  goods.forEach((g, i) => {
    const n = i + 1, y = 118 + i * 34;
    op.push(text(`op_g${n}`, 16, y, 80, 30), text(`op_s${n}`, 100, y, 44, 30), text(`op_h${n}`, 154, y, 80, 30),
      button(`op_buy_${n}`, "opClick", 236, y, 102, 30), button(`op_sell_${n}`, "opClick", 342, y, 98, 30),
      button(`op_harv_${n}`, "opClick", 448, y, 94, 30, "-", 14), button(`op_div_${n}`, "opClick", 548, y, 112, 30, "-", 14));
  });
  op.push(label("2. Build one (pays the goods; place the piece yourself)", 16, 292, 500, 20));
  ["road", "village", "town", "city"].forEach((k, i) => op.push(button(`op_build_${k}`, "opClick", 16 + i * 162, 314, 156, 30), text(`op_need_${k}`, 18 + i * 162, 344, 154, 34, 12, 'color="#8fa3b8" alignment="UpperLeft" resizeTextForBestFit="true" resizeTextMinSize="9" resizeTextMaxSize="12"')));
  ["village", "town", "city"].forEach((k, i) => op.push(button(`op_slot_${k}`, "opClick", 16 + i * 162, 380, 156, 30, "-", 14)));
  op.push(button("op_transfer", "opClick", 502, 380, 158, 30, "Deal with company"));
  op.push(text("op_div", 16, 416, 644, 48, 15, 'alignment="UpperLeft"'));
  op.push(button("op_pay", "opClick", 16, 470, 150, 34), button("op_hold", "opClick", 172, 470, 150, 34), button("op_undo", "opClick", 328, 470, 332, 34, "-", 14));
  for (let k = 1; k <= 8; k++) op.push(button(`op_eff_${k}`, "opClick", 16 + ((k - 1) % 4) * 162, 510 + Math.floor((k - 1) / 4) * 34, 156, 30, "-", 13));
  op.push(text("op_free", 16, 578, 644, 22, 14, 'color="#ffe08a"'));

  const tr = [];
  tr.push(text("tr_title", 16, 8, 520, 30, 18, 'fontStyle="Bold"'));
  // only floated companies are shown, packed to the left; a TTS dropdown's options can't change while it runs
  for (let k = 1; k <= companies.length - 1; k++) tr.push(`<Button id="tr_pick_${k}" onClick="trPick" ${at(16 + ((k - 1) % 5) * 105, 42 + Math.floor((k - 1) / 5) * 36, 100, 32)} fontSize="16" color="#33506e" textColor="#ffffff">-</Button>`);
  tr.push(text("tr_heada", 130, 78, 70, 22, 14), text("tr_headb", 206, 78, 70, 22, 14));
  const rows = [...goods.map((g, i) => [`g${i + 1}`, g.name]), ["c", "Cash"], ...harvesters.map((h, i) => [`h${i + 1}`, `${h.phase}-harvester`])];
  rows.forEach(([id, name], i) => {
    const steps = id === "c" ? [["m", 50], ["m", 10], ["m", 1], ["p", 1], ["p", 10], ["p", 50]] : [["m", 1], ["p", 1]];
    const bw = id === "c" ? 40 : 62;
    tr.push(`<Panel id="tr_row_${id}" active="false" ${at(0, 102 + i * 31, 550, 30)}>` + [
      label(name, 16, 0, 110, 28, 15), text(`tr_a_${id}`, 130, 0, 70, 28), text(`tr_b_${id}`, 206, 0, 70, 28),
      ...steps.map(([s, a], k) => button(`tr_step_${id}_${s}${a}`, "trClick", 276 + (id === "c" ? (k < 3 ? k * 43 - 0 : 20 + k * 43) - 0 : k * 66), 1, bw - 2, 27, `${s === "p" ? "+" : "-"}${a === 1 ? "" : a}${a === 1 && id === "c" ? "1" : ""}`, 14)),
      id === "c" ? "" : text(`tr_n_${id}`, 420, 0, 120, 28),
    ].join("") + `</Panel>`);
  });
  const y = 102 + rows.length * 31 + 4;
  tr.push(text("tr_n_c", 420, 78, 124, 22, 14));
  tr.push(text("tr_sum", 16, y, 520, 70, 15, 'alignment="UpperLeft"'));
  tr.push(button("tr_confirm", "trClick", 16, y + 76, 250, 36, "Confirm"), button("tr_cancel", "trClick", 284, y + 76, 250, 36, "Cancel"));

  // the certificate question, and the money transfer
  const sd = [text("sd_title", 16, 8, 468, 32, 20, 'fontStyle="Bold"'), text("sd_body", 16, 44, 468, 66, 16, 'alignment="UpperLeft"')];
  for (let k = 1; k <= 7; k++) sd.push(button(`sd_opt_${k}`, "sdClick", 16 + ((k - 1) % 4) * 118, 114 + Math.floor((k - 1) / 4) * 42, 112, 36));
  sd.push(button("sd_cancel", "sdClick", 370, 156, 112, 36, "Cancel"));
  const mp = [text("mp_title", 16, 8, 468, 32, 18, 'fontStyle="Bold"'), text("mp_amount", 16, 42, 120, 36, 26)];
  [100, 50, 10, 5, 1].forEach((n, i) => mp.push(button(`mp_step_p${n}`, "mpClick", 140 + i * 68, 42, 62, 30, `+${n}`), button(`mp_step_m${n}`, "mpClick", 140 + i * 68, 76, 62, 30, `-${n}`)));
  mp.push(button("mp_clear", "mpClick", 16, 78, 110, 28, "Clear"), label("Give it to", 16, 112, 200, 22));
  const coRows = Math.ceil(companies.length / 5);
  for (let k = 1; k <= 6 + companies.length; k++) mp.push(button(`mp_to_${k}`, "mpClick", k <= 6 ? 16 + ((k - 1) % 3) * 158 : 16 + ((k - 7) % 5) * 94, 136 + (k <= 6 ? Math.floor((k - 1) / 3) : 2 + Math.floor((k - 7) / 5)) * 36, k <= 6 ? 152 : 88, 32, "-", 14));
  mp.push(button("mp_cancel", "mpClick", 16, 140 + (2 + coRows) * 36, 468, 32, "Cancel"));
  const tb = [text("tb_text", 14, 4, 400, 36, 17, 'fontStyle="Bold"'), button("tb_end", "tbClick", 420, 6, 110, 32), button("tb_undo", "undoClick", 536, 6, 80, 32, "Undo"), button("tb_fix", "fixClick", 622, 6, 110, 32, "Fix")];
  const rb = [text("rb_text", 14, 4, 520, 30, 14), button("rb_dn", "rbClick", 14, 38, 50, 30, "-5", 13), button("rb_go", "rbClick", 70, 38, 160, 30, "Bribe", 14), button("rb_up", "rbClick", 236, 38, 50, 30, "+5", 13)];
  const au = [text("au_title", 16, 8, 600, 32, 18, 'fontStyle="Bold"')];
  privates.forEach((p, i) => {
    const n = i + 1, y = 46 + i * 38;
    au.push(text(`au_name_${n}`, 16, y, 210, 34, 15), text(`au_bids_${n}`, 228, y, 180, 34, 13, 'color="#ffe08a"'),
      button(`au_dn_${n}`, "auClick", 412, y, 40, 32, "-5", 13), button(`au_go_${n}`, "auClick", 456, y, 114, 32), button(`au_up_${n}`, "auClick", 574, y, 40, 32, "+5", 13));
  });
  const ay = 46 + privates.length * 38;
  au.push(text("au_cash", 16, ay + 2, 598, 34, 13), button("au_pass", "auClick", 16, ay + 34, 460, 34, "Pass"), button("au_skip", "auClick", 484, ay + 34, 130, 34, "Skip auction", 13));
  return panel("au", 630, ay + 78, "MiddleRight", "-20 0", au) + "\n" + panel("tb", 746, 44, "UpperCenter", "0 -140", tb) + "\n" + panel("rb", 560, 74, "UpperCenter", "0 -190", rb) + "\n" + panel("sd", 500, 204, "MiddleCenter", "0 120", sd) + "\n" + panel("mp", 500, 182 + (2 + Math.ceil(companies.length / 5)) * 36, "MiddleCenter", "0 -160", mp) + "\n" + panel("op", 676, 606, "MiddleRight", "-20 0", op) + "\n" + panel("tr", 556, y + 124, "MiddleLeft", "20 0", tr);
}
