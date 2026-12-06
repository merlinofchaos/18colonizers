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
    `<Panel id="op_head" ${at(0, 0, 676, 44)} color="#33506e" outline="#4a5a6a" outlineSize="1 1" raycastTarget="false"></Panel>`,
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
  tr.push(box(null, 10, 94, 296, 246, "#1a222b", "#33414f"), box(null, 308, 94, 296, 246, "#1a222b", "#33414f"), box(null, 10, 362, 596, 114, "#1d2a1f", "#3d7a4f"));
  for (const [s, x] of [["a", 10], ["b", 308]]) tr.push(`<Panel id="tr_band_${s}" ${at(x, 94, 296, 28)} color="#1a222b" outline="#4a5a6a" outlineSize="1 1" raycastTarget="false"></Panel>`);
  tr.push(text("tr_head_a", 16, 97, 286, 22, 15, 'fontStyle="Bold"'), text("tr_head_b", 314, 97, 286, 22, 15, 'fontStyle="Bold"'));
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
  // the question: a header in the deciding player's color, the choices, and Cancel
  const sd = [`<Panel id="sd_head" ${at(0, 0, 500, 42)} color="#33506e" outline="#4a5a6a" outlineSize="1 1" raycastTarget="false"></Panel>`,
    text("sd_title", 14, 6, 340, 30, 18, 'fontStyle="Bold" color="#ffffff"'), text("sd_for", 354, 8, 134, 26, 13, 'color="#ffffff" alignment="MiddleRight"'),
    text("sd_body", 16, 50, 468, 64, 15, 'alignment="UpperLeft"')];
  for (let k = 1; k <= 7; k++) sd.push(button(`sd_opt_${k}`, "sdClick", 16 + ((k - 1) % 4) * 118, 118 + Math.floor((k - 1) / 4) * 42, 112, 38, "-", 13));
  sd.push(text("sd_note", 16, 202, 340, 22, 12, 'color="#8fa3b8"'), button("sd_cancel", "sdClick", 370, 160, 112, 36, "Cancel"));

  // moving money by hand: from one holder to another, like a deal
  const mp = [text("mp_title", 16, 8, 584, 26, 19, 'fontStyle="Bold"'), label("For putting things right. In play the panels move money themselves.", 16, 36, 584, 18, 12),
    box(null, 10, 58, 296, 178, "#1a222b", "#33414f"), box(null, 310, 58, 296, 178, "#1a222b", "#33414f"),
    text("mp_from_h", 16, 62, 280, 22, 15, 'fontStyle="Bold"'), text("mp_to_h", 316, 62, 280, 22, 15, 'fontStyle="Bold"')];
  const parties = 1 + 5 + companies.length;
  for (const [side, x0] of [["from", 16], ["to", 316]]) {
    for (let k = 1; k <= parties; k++) mp.push(button(`mp_${side}_${k}`, "mpClick", x0 + ((k - 1) % 4) * 71, 88 + Math.floor((k - 1) / 4) * 32, 67, 28, "-", 13));
    mp.push(text(`mp_${side}_after`, x0, 214, 284, 20, 14, 'color="#8fa3b8"'));
  }
  mp.push(label("Amount", 16, 244, 60, 30, 14));
  [["m50", "-50", 44], ["m10", "-10", 40], ["m1", "-1", 34]].forEach(([id, s, w], k) => mp.push(button(`mp_step_${id}`, "mpClick", [80, 128, 172][k], 244, w, 30, s, 13)));
  mp.push(text("mp_amount", 210, 244, 80, 30, 22, 'fontStyle="Bold" color="#ffe08a" alignment="MiddleCenter"'));
  [["p1", "+1", 34], ["p10", "+10", 40], ["p50", "+50", 44], ["p100", "+100", 50]].forEach(([id, s, w], k) => mp.push(button(`mp_step_${id}`, "mpClick", [294, 332, 376, 424][k], 244, w, 30, s, 13)));
  mp.push(box(null, 10, 282, 596, 34, "#1d2a1f", "#3d7a4f"), text("mp_what", 16, 286, 584, 26, 15, 'color="#bfe6c8"'));
  mp.push(button("mp_go", "mpClick", 16, 324, 320, 34, "Move", 15), button("mp_clear", "mpClick", 342, 324, 124, 34, "Clear", 14), button("mp_cancel", "mpClick", 472, 324, 128, 34, "Cancel", 14));

  // the turn bar: whose turn in their color, what has happened, End turn, Undo, Fix
  const tb = [chip("tb_sw", 8, 7, 14, 34, 1), text("tb_text", 28, 2, 400, 24, 17, 'fontStyle="Bold"'), text("tb_sub", 28, 26, 400, 20, 12, 'color="#8fa3b8"'),
    button("tb_end", "tbClick", 436, 8, 110, 34), button("tb_undo", "undoClick", 552, 8, 180, 34, "Undo", 13), button("tb_fix", "fixClick", 738, 8, 72, 34, "Fix")];
  // the bandit's bribes
  const rb = [text("rb_title", 14, 4, 150, 24, 16, 'fontStyle="Bold"'), text("rb_help", 166, 4, 380, 30, 11, 'color="#8fa3b8" alignment="UpperLeft"')];
  for (let k = 1; k <= 5; k++) rb.push(chip(`rb_bid_${k}`, 14 + (k - 1) * 107, 36, 103, 24, 13));
  rb.push(text("rb_where", 14, 62, 530, 18, 12, 'color="#8fa3b8"'), button("rb_dn", "rbClick", 14, 84, 50, 32, "-5", 13), button("rb_go", "rbClick", 70, 84, 170, 32, "Bribe", 15), button("rb_up", "rbClick", 246, 84, 50, 32, "+5", 13), text("rb_cash", 306, 84, 240, 32, 13, 'color="#8fa3b8"'));
  // the auction: who bids, the lot on sale in a gold box, and every private in a list
  const au = [text("au_title", 16, 8, 470, 28, 19, 'fontStyle="Bold"'), chip("au_who", 496, 8, 144, 28, 14)];
  for (let k = 1; k <= 5; k++) au.push(chip(`au_pl_${k}`, 16 + (k - 1) * 125, 42, 121, 26, 13));
  au.push(box(null, 10, 74, 636, 150, "#161c23", "#c9a227", "2 2"));
  au.push(text("au_lot_name", 16, 80, 420, 26, 18, 'fontStyle="Bold"'), text("au_lot_price", 440, 80, 200, 26, 13, 'color="#8fa3b8" alignment="MiddleRight"'));
  au.push(text("au_lot_text", 16, 106, 624, 40, 13, 'color="#c8d4e4" alignment="UpperLeft"'), text("au_lot_state", 16, 148, 624, 24, 15, 'color="#ffe08a"'));
  au.push(button("au_dn", "auClick", 16, 180, 50, 36, "-5", 14), button("au_go", "auClick", 70, 180, 180, 36, "Bid", 16), button("au_up", "auClick", 254, 180, 50, 36, "+5", 14), button("au_pass", "auClick", 490, 180, 150, 36, "Pass", 15));
  au.push(label("All privates", 16, 230, 300, 18, 12));
  privates.forEach((p, i) => {
    const n = i + 1, y = 250 + i * 22;
    au.push(text(`au_num_${n}`, 16, y, 32, 20, 14, 'color="#8fa3b8"'), text(`au_name_${n}`, 50, y, 200, 20, 14), text(`au_price_${n}`, 256, y, 60, 20, 14),
      text(`au_pays_${n}`, 320, y, 80, 20, 14, 'color="#8fa3b8"'), text(`au_bids_${n}`, 404, y, 236, 20, 14, 'color="#8fa3b8"'));
  });
  const ay = 250 + privates.length * 22;
  au.push(text("au_note", 16, ay + 6, 480, 30, 11, 'color="#8fa3b8" alignment="UpperLeft"'), button("au_skip", "auClick", 510, ay + 6, 130, 30, "Skip auction", 13));
  return panel("au", 656, ay + 44, "MiddleRight", "-20 0", au) + "\n" + panel("tb", 820, 50, "UpperCenter", "0 -140", tb) + "\n" + panel("rb", 560, 124, "UpperCenter", "0 -196", rb) + "\n" + panel("sd", 500, 232, "MiddleCenter", "0 120", sd) + "\n" + panel("mp", 616, 368, "MiddleCenter", "0 -160", mp) + "\n" + panel("op", 676, 724, "MiddleRight", "-20 0", op) + "\n" + panel("tr", 616, 620, "MiddleLeft", "20 0", tr);
}
