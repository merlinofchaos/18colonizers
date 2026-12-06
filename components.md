# 18Colonizers: component inventory

Everything a physical copy needs, grouped by how it's made, with the counts the rules and playtests call for. Each item has a **status**:
- **designed:** on the print and play design canvas
- **to design:** not drawn yet
- **to make:** no generator or print file yet
- **to test:** made but not proven
- **have:** made or on hand for the playtest copy

Counts are for 3 to 5 players.

## 1. Printed on paper: boards and sheets

| Item | Count | Size | Status |
|---|---|---|---|
| Stock market | 1 | 10.2 x 7.7 in, one Letter sheet. The market grid, with the title, operating order, phase chart, key and price moves in the staircase. | designed; print file made |
| Shares | 1 | 10.2 x 15.4 in, two Letter sheets folded once. Top: the IPO, 8 card-size spaces with par spots, the round track and the cash and certificate limits. Bottom: the bank pool, 8 spaces with room to fan a stack, and its rules. | designed; print file made |
| Resource market | 1 | 10.2 x 7.7 in, one Letter sheet. Price tracks, stock bins, import price, exports by phase, price moves. | designed; print file made |
| Revenue track | 1 | 8.5 x 5.5 in, half a Letter sheet. Spaces 0 to 50: each company's last dividend per share. | designed; print file made |
| Charters | 8 | Half letter. Treasury, harvester limit, 7 storage spaces by phase, markers, slot fees, build costs. Harvesters go on its Harvester spaces. | designed |
| Player aid | 5 | Half letter, two-sided. Front: game rounds, the stock round with the bandit (optional rule) at its end, parring a company, game end. Back: the operating round in the charter's seven steps, the network, harvesting, dividends, forced harvester purchase. | designed |
| Rules | 1 | | rulebook/rulebook.md, built to PDF and EPUB by tools/gen-rulebook.mjs; proofreading to do |

## 2. Printed cards

| Card | Count | Size | Status |
|---|---|---|---|
| Share certificates | 72: 8 companies × (1 president + 8 shares) | 63 × 44 mm, landscape | designed |
| Harvesters | 35: 1 ×8, 2 ×4, 3 ×4, 4 ×2, 5 ×3, 6 ×2, 8 ×12 | 63 × 44 mm, single-sided: each shows one number, the goods it works. The 8 is unlimited in the rules; 12 has always been enough. | designed |
| Privates | 7 | 63 × 44 mm, landscape, the certificate size, printed duplex with a sea-blue back; they store with the harvesters | designed |
| Card backs | for the privates, and the certificates if printed singly | sea blue, "18Colonizers" | designed |

## 3. 3D printed

| Piece | Count | Spec | Status |
|---|---|---|---|
| Terrain hexes | 19: brick 5, lumber 4, bread 4, iron 3, gold 3 | Pointy-top, 38 mm edge (65.8 mm flat to flat). Two 1.5 mm layers: hidden knobs on the right-hand edges, sockets on the left. A third-circle well at each corner (6 mm across, 1.2 mm deep). Face: terrain color with the icon and name inlaid in a second color, 0.6 mm deep. `hexes.scad` / `make-hexes.sh` export a body and an inlay STL per good. | modeled; tested (the lumber hex) |
| Spare hexes | 5, one of each good | For the resource variance variant (rules §14) and replacements | modeled (same files) |
| Hex bag | 1 | A cloth drawstring bag that holds all 24 hexes. Setup draws the 19 island hexes from it, which is how the island is randomized (the hexes are colored plastic, so they can't be shuffled face down). Bought, not printed; it also stores the hexes in the island tray. | have |
| Sea frame | 6 sections | One per side of the island, each 168 mm long and 3 mm thick in the hexes' two layers. It carries knobs where the coastal hexes have sockets and sockets (hidden under its top) where they have knobs, and the outer part of every coastal corner well. Cut through the outermost corners, clear of every joint; the sections butt together and are held by the hexes. `sea-frame.scad` / `make-sea-frame.sh`. | modeled |
| Villages | 12 | A disc round one marker well. Every settlement's base is as wide as its top, with three road channels (6.8 × 3.4 mm) along the corner's edges, and a 5.8 mm peg for the corner well. Marker wells are 10.8 mm across and 2 mm deep, so markers sit loose. The rules don't limit villages; playtests never had more than 7. | modeled (`pieces.scad`); reprinting |
| Towns | 6 | A stadium round two marker wells, on the same base. The rules fix 6. | modeled |
| Cities | 3 | A rounded triangle round three marker wells, on the same base. The rules fix 3. | modeled |
| Roads | 40 | 25 × 6 × 3 mm, square ends, one neutral color. Fits between two cities on one edge: each road stops 0.5 mm short of a settlement's 12 mm core and runs under its top in a channel. The rules don't limit roads; playtests used up to 32 at once. | modeled |
| Bandit | 1 | The mod's pawn, 25 mm tall and 16.5 mm across the base, printed in black | modeled |
| Storage boxes | 12 | `tools/print3d/storage/`, on the 1862 box template (latching sliding lids, hex-lattice tops): 8 company boxes (each holds one company's certificates on two rails, with its markers and tokens underneath; a lid window shows the top certificate; they go in the IPO at setup), a harvester box (harvesters and privates on rails, the par discs and round marker underneath), an island tray (sea frame, bandit and priority marker, and the hex bag), and shallow goods and settlement boxes stacked. One 46 mm layer of a box 285 × 222 mm inside (the island tray deep enough for two stacks of 12 printed hexes in their bag); the boards, charters, player aids and rulebook (about 25 mm) lie flat above: a box about 285 × 222 × 72 mm inside. The hexes go in a cloth draw bag, which also randomizes them for setup. | modeled |
| Goods cubes | 130 ones at 8 mm (26 per good: 25 + 1 price marker); 40 fives at 12 mm (8 per good) | Chamfered edges. Each good is told apart without color: Lumber has wood grain, Brick a brick-wall texture, Bread a baker's score, Iron is printed in sparkle black and Gold in silk gold. One plate per good holds its 26 small and 8 large cubes: `lumber_set.stl`, `brick_set.stl`, `bread_set.stl`, and `goods_set.stl` (plain) twice, for Iron and Gold. | modeled |
| Discs for the stickers | 32 at 10 × 5 mm (company markers); 40 at 12 × 5 mm (8 share price tokens, 8 revenue tokens, 24 par discs) and 1 at 12 × 10 mm (the round marker, taller so it stands out) | Stickered from section 6. `company_plate.stl` prints one company's 4 markers and its share price token, once per company in its color; `tokens_plate.stl` prints the 24 par discs and the round marker, in white. | modeled |

## 4. Discs and markers (wooden discs with stickers, or printed)

| Piece | Count | Spec | Status |
|---|---|---|---|
| Company markers | 32, 4 per company | 10 mm, company color with symbol and ID | designed |
| Share price markers | 8 | 12 mm, double-sided: the front shows the company; the back, once it has operated this OR, is pale with a bar. Flipped back at the start of the next OR. On the model of the 1889 sticker set. | designed |
| Par discs | 24: eight each of 65\|70, 75\|80, 90\|100 | 12 mm, double-sided, "PAR" over the value. Sits on the spot left of the company's IPO space. | designed |
| Round marker | 1 | 12 mm disc with the round-marker art shared with 18Dragon. The track runs right to left: SR ← OR 1 ← OR 2 ← OR 3. | decided |
| Priority marker | 1 | A robber baron's top hat, 22 mm across and 19 mm tall, printed in black (`priority.stl`); the mod uses the same shape | modeled |

## 5. Stickers

| Sheet | For |
|---|---|
| Markers (`print/stickers/`, one Letter sheet for the Cameo's Print & Cut) | 32 company markers, 8 share price tokens front and back, 8 revenue tokens (front only), 24 par discs front and back, 1 round marker: 105 stickers. Made by `node tools/stickers.mjs`. |

## Not in the set

**Money: poker chips.** The bank holds $12,000. The rules should say what a chip set needs: about $12,000 in all, including $1s, since payouts are whole dollars per share.

## Tests before committing to a method

| Test | What it settles | Status |
|---|---|---|
| **Hex face, multi-color print** | A lumber hex with an inlaid icon and name. | passed: the inlay prints clean |
| **Interlock fit** | Knob clearance (`CLR`, 0.15 mm) and the snap | passed: tight and good |
| **Corner well and peg** | Three tiles round one corner, with a village, town and city on it: peg clearance (`PEG_CLR`, 0.2 mm), and whether the pieces sit square and stay put | to make (only the village exists) |
| **Settlement pieces and roads** | First print: pegs loose (5.2 mm in a 6 mm well), towns and cities tippy on a 12 mm post, marker wells too shallow (0.6 mm). Remodeled: 5.8 mm peg, full-width base with road channels, 2 mm wells with 0.4 mm clearance. | reprinting |
| **Cube colors and sizes** | The printed cubes held against the printed hexes, markets and charters, to match colors (iron especially), and whether a 12 mm five reads at a glance beside the 8 mm ones | to print |
| **Card print** | Duplex alignment for the privates, readable text at 63 × 44 mm, and sleeve fit | to make |
| **Stock market spacing** | Whether a stack of share price markers fits a market cell, and whether the IPO spaces hold the certificates | after the markers are chosen |

## What has a generator today

- **The TTS mod** generates every piece as textures (`tools/gen-art.mjs`, `tools/gen-tts.mjs`).
- **The hexes** have `tools/print3d/hexes.scad` and `make-hexes.sh`; the original test is `hex-test.scad`.
- **The sea frame** has `tools/print3d/sea-frame.scad` and `make-sea-frame.sh`.
- **The island pieces** (settlements, roads, bandit) have `tools/print3d/pieces.scad` and `make-pieces.sh`.
- **Nothing for print yet:** the paper sheets, the card PDFs.
