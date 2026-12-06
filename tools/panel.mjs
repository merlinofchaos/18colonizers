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
  const goodChip = (id, g, x, y, s = 24) => `<Image${id ? ` id="${id}"` : ""} image="good-${g.id}" tooltip="${esc(g.name)}" ${at(x, y, s, s)} preserveAspect="true"></Image>`;
  // a chip: a button nobody clicks, colored by the script (done, now, next, later)
  const chip = (id, x, y, w, h, size = 13) =>
    `<Button id="${id}" interactable="false" ${at(x, y, w, h)} fontSize="${size}" color="#1a222b" textColor="#8fa3b8" colors="#1a222b|#1a222b|#1a222b|#1a222b">-</Button>`;
  // boxes that group the panel, drawn first so they sit underneath; the script frames the current step's in gold
  const box = (id, x, y, w, h, fill, line, size = "1 1") => `<Panel${id ? ` id="${id}"` : ""} ${at(x, y, w, h)} color="${fill}" outline="${line}" outlineSize="${size}" raycastTarget="false"></Panel>`;
  const op = [
    box(null, 10, 60, 656, 54, "#1a222b", "#33414f"),
    box(null, 10, 144, 656, 50, "#2a2410", "#4a3f1c"),
    box("op_box_table", 10, 196, 656, 192, "#161c23", "#33414f", "2 2"),
    box("op_box_build", 10, 390, 656, 140, "#161c23", "#33414f", "2 2"),
    box("op_box_pay", 10, 532, 656, 92, "#161c23", "#33414f", "2 2"),
  ];
  op.push(text("op_title", 16, 8, 430, 34, 22, 'fontStyle="Bold"'), button("op_end", "opClick", 452, 10, 128, 30, "End turn"), button("op_close", "opClick", 588, 10, 72, 30, "Close"));
  op.push(text("op_sub", 16, 42, 644, 22, 14, 'color="#8fa3b8"'));
  // the operating order: who has gone, who is operating, who is next
  op.push(label("Operating order: highest share price first", 16, 64, 500, 18, 12));
  for (let k = 1; k <= companies.length; k++) op.push(chip(`op_ord_${k}`, 16 + (k - 1) * 81, 84, 77, 26, 13));
  // the steps of a turn, and what to do now
  ["1 Trade", "2 Build", "3 Harvest", "4 Sell", "5 Pay", "6 Harvesters", "End"].forEach((s, k) => op.push(chip(`op_step_${k + 1}`, 16 + k * 92.6, 116, 88.6, 26, 13)));
  op.push(text("op_now", 16, 146, 488, 46, 14, 'color="#ffe08a" alignment="UpperLeft"'), button("op_skip", "opClick", 510, 150, 150, 36, "-", 14));
  op.push(label("Good", 16, 198, 60, 20), label("Stock", 96, 198, 60, 20), label("Company", 150, 198, 90, 20), text("op_lbl_1", 236, 198, 200, 20, 14), text("op_lbl_3", 448, 198, 100, 20, 14), text("op_lbl_4", 548, 198, 120, 20, 14));
  goods.forEach((g, i) => {
    const n = i + 1, y = 220 + i * 34;
    op.push(goodChip(null, g, 20, y + 2, 26), text(`op_s${n}`, 100, y, 44, 30), text(`op_h${n}`, 154, y, 80, 30),
      button(`op_buy_${n}`, "opClick", 236, y, 102, 30), button(`op_sell_${n}`, "opClick", 342, y, 98, 30),
      button(`op_harv_${n}`, "opClick", 448, y, 94, 30, "-", 14), button(`op_div_${n}`, "opClick", 548, y, 112, 30, "-", 14));
  });
  op.push(text("op_lbl_2", 16, 394, 600, 20, 14));
  ["road", "village", "town", "city"].forEach((k, i) => {
    op.push(button(`op_build_${k}`, "opClick", 16 + i * 162, 416, 156, 30));
    for (let n = 1; n <= 5; n++) op.push(`<Image id="op_cost_${k}_${n}" active="false" ${at(18 + i * 162 + (n - 1) * 26, 450, 22, 22)} preserveAspect="true"></Image>`);
    op.push(text(`op_need_${k}`, 18 + i * 162, 476, 154, 18, 12, 'color="#8fa3b8" resizeTextForBestFit="true" resizeTextMinSize="9" resizeTextMaxSize="12"'));
  });
  ["village", "town", "city"].forEach((k, i) => op.push(button(`op_slot_${k}`, "opClick", 16 + i * 162, 498, 156, 30, "-", 14)));
  op.push(button("op_transfer", "opClick", 502, 498, 158, 30, "Deal with a company"));
  op.push(text("op_div", 16, 534, 644, 48, 15, 'alignment="UpperLeft"'));
  op.push(button("op_pay", "opClick", 16, 586, 150, 34), button("op_hold", "opClick", 172, 586, 150, 34), button("op_undo", "opClick", 328, 586, 332, 34, "-", 14));
  for (let k = 1; k <= 8; k++) op.push(button(`op_eff_${k}`, "opClick", 16 + ((k - 1) % 4) * 162, 626 + Math.floor((k - 1) / 4) * 34, 156, 30, "-", 13));
  op.push(text("op_free", 16, 694, 644, 22, 14, 'color="#ffe08a"'));

  // the deal panel: what each company gives in its own column, what happens in words, and who has agreed
  const tr = [];
  tr.push(text("tr_title", 16, 8, 584, 28, 19, 'fontStyle="Bold"'));
  for (let k = 1; k <= companies.length - 1; k++) tr.push(`<Button id="tr_pick_${k}" onClick="trPick" ${at(16 + (k - 1) * 84, 40, 80, 30)} fontSize="16" color="#33506e" textColor="#ffffff">-</Button>`);
  tr.push(text("tr_mode", 16, 74, 584, 20, 13, 'color="#8fa3b8"'));
  // a box behind each company's column, and one around what happens: drawn first, so they sit underneath
  const box = (x, y, w, h, fill, line) => `<Panel ${at(x, y, w, h)} color="${fill}" outline="${line}" outlineSize="1 1" raycastTarget="false"></Panel>`;
  tr.push(box(10, 94, 296, 246, "#1a222b", "#33414f"), box(308, 94, 296, 246, "#1a222b", "#33414f"), box(10, 362, 596, 114, "#1d2a1f", "#3d7a4f"));
  tr.push(text("tr_head_a", 16, 98, 286, 22, 15, 'fontStyle="Bold"'), text("tr_head_b", 314, 98, 286, 22, 15, 'fontStyle="Bold"'));
  // slots: goods 1-5 and cash 6 on both sides; after the dividend, harvesters 1-7 on the seller's side
  const rowsOf = [...goods.map((g, i) => [`g${i + 1}`, g.name, i + 1]), ["c", "Cash", 6], ...harvesters.map((h, i) => [`h${i + 1}`, `A ${h.phase}`, i + 1])];
  for (const side of ["a", "b"]) {
    const x0 = side === "a" ? 16 : 314;
    rowsOf.forEach(([id, name, slot]) => {
      const y = 124 + (slot - 1) * 30, b = (k, s, x, w) => button(`tr_give_${side}_${id}_${k}`, "trClick", x, 1, w, 27, s, 14);
      const inner = id === "c"
        ? [label(name, 0, 0, 44, 28, 14), b("m10", "-10", 46, 30), b("m1", "-1", 78, 26), text(`tr_v_${side}_${id}`, 106, 0, 44, 28, 15, 'alignment="MiddleCenter"'), b("p1", "+1", 152, 26), b("p10", "+10", 180, 30), b("p50", "+50", 212, 32)]
        : [id[0] === "g" ? goodChip(null, goods[Number(id.slice(1)) - 1], 4, 2, 24) : label(name, 0, 0, 58, 28, 14), b("m1", "-", 60, 30), text(`tr_v_${side}_${id}`, 92, 0, 48, 28, 15, 'alignment="MiddleCenter"'), b("p1", "+", 142, 30), text(`tr_note_${side}_${id}`, 178, 0, 108, 28, 12, 'color="#8fa3b8"')];
      tr.push(`<Panel id="tr_row_${side}_${id}" active="false" ${at(x0, y, 286, 30)}>` + inner.join("") + `</Panel>`);
    });
  }
  tr.push(text("tr_what", 16, 366, 584, 20, 14, 'color="#bfe6c8"'));
  for (const [w, y] of [["a", 388], ["b", 414]]) {
    tr.push(text(`tr_w${w}_lead`, 16, y, 250, 24, 14, 'color="#bfe6c8"'));
    for (let k = 1; k <= goods.length; k++) tr.push(`<Image id="tr_w${w}_i${k}" active="false" ${at(266 + (k - 1) * 64, y + 1, 22, 22)} preserveAspect="true"></Image>`, text(`tr_w${w}_n${k}`, 290 + (k - 1) * 64, y, 38, 24, 14, 'color="#bfe6c8"'));
  }
  tr.push(text("tr_what_more", 16, 440, 584, 38, 13, 'color="#bfe6c8" alignment="UpperLeft"'));
  tr.push(text("tr_after_a", 16, 480, 286, 18, 12, 'color="#8fa3b8"'), text("tr_after_b", 314, 480, 286, 18, 12, 'color="#8fa3b8"'));
  tr.push(text("tr_status_a", 16, 502, 286, 22, 14), text("tr_status_b", 314, 502, 286, 22, 14));
  tr.push(text("tr_sum", 16, 526, 584, 24, 14, 'color="#ffb37a"'));
  tr.push(button("tr_confirm", "trClick", 16, 554, 300, 36, "Agree"), button("tr_clear", "trClick", 322, 554, 130, 36, "Clear"), button("tr_cancel", "trClick", 458, 554, 142, 36, "Cancel deal"));
  tr.push(label("Changing anything after a president agrees asks both again.", 16, 594, 584, 18, 12));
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
  return panel("au", 630, ay + 78, "MiddleRight", "-20 0", au) + "\n" + panel("tb", 746, 44, "UpperCenter", "0 -140", tb) + "\n" + panel("rb", 560, 74, "UpperCenter", "0 -190", rb) + "\n" + panel("sd", 500, 204, "MiddleCenter", "0 120", sd) + "\n" + panel("mp", 500, 182 + (2 + Math.ceil(companies.length / 5)) * 36, "MiddleCenter", "0 -160", mp) + "\n" + panel("op", 676, 724, "MiddleRight", "-20 0", op) + "\n" + panel("tr", 616, 620, "MiddleLeft", "20 0", tr);
}
