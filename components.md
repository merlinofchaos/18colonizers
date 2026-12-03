# 18Colonizers: component inventory

Everything a physical copy needs, grouped by how it's made, with the counts the rules and playtests call for. Each item has a **status**:
- **designed:** on the print and play design canvas
- **to design:** not drawn yet
- **to make:** no generator or print file yet
- **to test:** made but not proven

Counts are for 3 to 5 players.

## 1. Printed on paper: boards and sheets

| Item | Count | Size | Status |
|---|---|---|---|
| Stock market | 1 | 10.2 x 7.7 in, one Letter sheet. The market grid, with the title, operating order, phase chart, key and price moves in the staircase. | designed; print file made |
| Shares | 1 | 10.2 x 15.4 in, two Letter sheets folded once. Top: the IPO, 8 card-size spaces with par spots, the round track and the cash and certificate limits. Bottom: the bank pool, 8 spaces with room to fan a stack, and its rules. | designed; print file made |
| Resource market | 1 | 10.2 x 7.7 in, one Letter sheet. Price tracks, stock bins, import price, exports by phase, price moves. | designed; print file made |
| Charters | 8 | Half letter. Treasury, harvester limit, 7 storage spaces by phase, markers, slot fees, build costs. Harvesters lie above the charter. | designed |
| Player aid | 5 | Half letter, two-sided. Front: game rounds, the stock round with the bandit (optional rule) at its end, parring a company, game end. Back: the operating round in the charter's seven steps, the network, harvesting, dividends, forced harvester purchase. | designed |
| Rules | 1 | | rules-draft.md; layout to do |

## 2. Printed cards

| Card | Count | Size | Status |
|---|---|---|---|
| Share certificates | 72: 8 companies × (1 president + 8 shares) | 63 × 44 mm, landscape | designed |
| Harvesters | 35: 1 ×8, 2/1+1 ×4, 2+1 ×4, 3+1/2+2 ×2, 3+2/2+3 ×3, 4+2/3+3 ×2, 4+4 ×12 | 63 × 44 mm, printed duplex: one face per side, single-faced cards the same face on both sides. The 4+4 is unlimited in the rules; 12 has always been enough. | designed |
| Privates | 7 | 63 × 88 mm (poker) | designed; wording pass to do |
| Card backs | for the privates, and the certificates if printed singly | sea blue, "18Colonizers" | designed (harvester back) |

## 3. 3D printed

| Piece | Count | Spec | Status |
|---|---|---|---|
| Terrain hexes | 19: lumber 4, bread 4, meat 5, brick 3, iron 3 | Pointy-top, 38 mm edge (65.8 mm flat to flat). Two 1.5 mm layers: hidden knobs on the right-hand edges, sockets on the left. A third-circle well at each corner (6 mm across, 1.2 mm deep). Face: terrain colour with icon and name, multi-colour print (stickers as the fallback). | designed; to test |
| Spare hexes | 5, one of each good | For replacements and other island shapes later | to make |
| Sea frame | 6 sections | One per side. Left sections carry knobs and go down first; right sections carry sockets and go down last. Supplies the outer third of each coastal corner's well. | to design |
| Villages | 12 | A disc round one marker well. Every settlement stands on a narrow 12 mm base, 3.5 mm tall, with a peg for the corner well; its wide top overhangs the base, so roads pass underneath. The rules don't limit villages; playtests never had more than 7. | modelled (`pieces.scad`) |
| Towns | 6 | A stadium round two marker wells, on the same base. The rules fix 6. | modelled |
| Cities | 3 | A rounded triangle round three marker wells, on the same base. The rules fix 3. | modelled |
| Roads | 30 | 25 × 6 × 3 mm, square ends, one neutral colour. Fits between two cities on one edge: 38 mm less two 12 mm bases leaves 26 mm, and the road runs under the overhanging tops. The rules don't limit roads; playtests never used more than 24. | modelled |
| Bandit | 1 | The mod's pawn, 25 mm tall and 16.5 mm across the base, printed in black | modelled |
| Goods cubes | 130 ones at 8 mm (26 per good: 25 + 1 price marker); 40 fives at 12 mm (8 per good) | Chamfered edges. Brick red, lumber green, meat pink, bread yellow, iron black. `goods_ones_plate.stl` and `goods_fives_plate.stl` print one colour's set each. | modelled |
| Discs for the stickers | 32 at 10 × 5 mm (company markers); 33 at 12 × 5 mm (8 share price tokens, 24 par discs, 1 round marker) | Stickered from section 6. `company_plate.stl` prints one company's 4 markers and its share price token, once per company in its colour; `tokens_plate.stl` prints the 24 par discs and the round marker, in white. | modelled |

## 4. Discs and markers (wooden discs with stickers, or printed)

| Piece | Count | Spec | Status |
|---|---|---|---|
| Company markers | 32, 4 per company | 10 mm, company colour with symbol and ID | designed |
| Share price markers | 8 | 12 mm, double-sided: the front shows the company; the back, once it has operated this OR, is pale with a bar. Flipped back at the start of the next OR. On the model of the 1889 sticker set. | designed |
| Par discs | 24: eight each of 65\|70, 75\|80, 90\|100 | 12 mm, double-sided, "PAR" over the value. Sits on the spot left of the company's IPO space. | designed |
| Round marker | 1 | 12 mm disc with the round-marker art shared with 18Dragon. The track runs right to left: SR ← OR 1 ← OR 2 ← OR 3. | decided |
| Priority marker | 1 | The one from the mod's design; the designer already has some printed | decided |

## 5. Stickers

| Sheet | For |
|---|---|
| Markers (`print/stickers/`, one Letter sheet for the Cameo's Print & Cut) | 32 company markers, 8 share price tokens front and back, 24 par discs front and back, 1 round marker: 97 stickers. Made by `node tools/stickers.mjs`. |
| Hex faces | Only if the multi-colour hex test fails: 24 hexagons (19 + 5 spares) |

## Not in the set

**Money: poker chips.** The bank holds $12,000. The rules should say what a chip set needs: about $12,000 in all, including $1s, since payouts are whole dollars per share.

## Tests before committing to a method

| Test | What it settles | Status |
|---|---|---|
| **Hex face, multi-colour print** | `print/3d/hex-test/`: a lumber hex with an inlaid icon and name, and a ladder of text sizes (3 to 6 mm), line widths (0.3 to 1.0 mm) and icons (8 and 12 mm). Print face down. Find the smallest clean text and line, and whether the 0.6 mm white inlay hides the green beneath. | ready to print |
| **Hex face, sticker** | The same hex in one colour with a printed hexagonal sticker, to compare cost, time and look. Needs a one-colour tile and a sticker sheet. | only if the multi-colour test fails |
| **Interlock fit** | Three or more tiles: knob clearance (`CLR`, 0.15 mm), the snap, lifting apart, and whether the joint stays hidden | to print (more tile_body copies) |
| **Corner well and peg** | Three tiles round one corner, with a village, town and city on it: peg clearance (`PEG_CLR`, 0.2 mm), and whether the pieces sit square and stay put | to make (only the village exists) |
| **Settlement pieces and roads** | `print/3d/pieces/`: whether 10 mm markers seat in the wells, whether the pegs hold in the corner wells, and whether two cities and a road fit on one edge (the model says yes, with 0.5 mm at each end; `part="edge_fit"` shows it) | ready to print |
| **Cube colours and sizes** | The printed cubes held against the printed hexes, markets and charters, to match colours (iron especially), and whether a 12 mm five reads at a glance beside the 8 mm ones | to print |
| **Card print** | Duplex alignment for the harvesters, readable text at 63 × 44 mm, and sleeve fit | to make |
| **Stock market spacing** | Whether a stack of share price markers fits a market cell, and whether the IPO spaces hold the certificates | after the markers are chosen |

## What has a generator today

- **The TTS mod** generates every piece as textures (`tools/gen-art.mjs`, `tools/gen-tts.mjs`).
- **The hex print test** has `tools/print3d/hex-test.scad`.
- **The island pieces** (settlements, roads, bandit) have `tools/print3d/pieces.scad` and `make-pieces.sh`.
- **Nothing for print yet:** the paper sheets, the card PDFs, the sticker sheets and the sea frame.
