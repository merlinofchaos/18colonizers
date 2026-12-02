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
| Stock market | 1 | Tabloid, 11 × 17 in. Grid with cap bands, yellow zone and par spaces. Under the staircase: round track, phase chart, key, price moves. On the right: eight IPO spaces at card size, a par disc spot left of each, and the bank pool. | designed |
| Resource market | 1 | Letter. Price tracks, stock bins, import price, exports by phase, price moves. | designed |
| Charters | 8 | Half letter. Treasury, harvester limit, 7 storage spaces by phase, markers, slot fees, build costs. Harvesters lie above the charter. | designed |
| Player aid | 5 | Turn order and the operating steps | to design |
| Bandit variant aid | 1 | | to design |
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
| Villages | 12 | A disc round one marker well, with a peg for the corner well. The rules don't limit villages; playtests never had more than 7. | designed (shape); test village made |
| Towns | 6 | A stadium round two marker wells, with a peg. The rules fix 6. | designed (shape); to make |
| Cities | 3 | A rounded triangle round three marker wells, with a peg. The rules fix 3. | designed (shape); to make |
| Roads | 30 | Generic, about 25 × 6 mm, along an edge between settlement pieces. The rules don't limit roads; playtests never used more than 24. | to design |
| Bandit | 1 | Pawn, for the variant | to make (the mod has a profile) |

## 4. Discs and markers (wooden discs with stickers, or printed)

| Piece | Count | Spec | Status |
|---|---|---|---|
| Company markers | 32, 4 per company | 10 mm, company colour with symbol and ID | designed |
| Share price markers | 8 | 12 mm, double-sided: the front shows the company; the back, once it has operated this OR, is pale with a bar. Flipped back at the start of the next OR. On the model of the 1889 sticker set. | designed |
| Par discs | 24: eight each of 65\|70, 75\|80, 90\|100 | 12 mm, double-sided, "PAR" over the value. Sits on the spot left of the company's IPO space. | designed |
| Round marker | 1 | 15 mm disc or cylinder. The track runs right to left: SR ← OR 1 ← OR 2 ← OR 3. | track designed; marker to choose |
| Phase marker | 1 | Sits on the phase chart row | to choose |
| Priority marker | 1 | Shows who has priority in the stock round | to design |

## 5. Bought

| Piece | Count | Spec | Status |
|---|---|---|---|
| Goods cubes, ones | 130: 26 of each good (25, plus 1 for the price marker) | 8 mm wooden cubes: brick red, lumber green, meat pink, bread yellow, iron black | to buy |
| Goods cubes, fives | 40, 8 of each good | A larger cube (about 12 mm) worth 5 goods, mostly for the market's stock bins, which have held 20 to 30 of a good. The engine sets no limit on goods; ones and fives together hold 65 of each. | to buy; size to test |
| Blank wooden discs | 32 at 10 mm, 32 at 12 mm, 1 at 15 mm | For the markers in section 4, if they're stickered rather than printed | to buy, if stickers |

## 6. Stickers

| Sheet | For |
|---|---|
| Markers | 32 company markers, 8 share price markers (both faces), 24 par discs (both faces) |
| Hex faces | Only if the multi-colour hex test fails: 24 hexagons (19 + 5 spares) |

## Not in the set

**Money: poker chips.** The bank holds $12,000. The rules should say what a chip set needs: about $12,000 in all, including $1s, since payouts are whole dollars per share.

## Rules text to fix

Section 2 says "Goods are counted, not pieces". That dates from before the cubes, when goods were only tallies. It will be replaced with the cubes once the current playtest ends (the rules can't change mid-match).

## Tests before committing to a method

| Test | What it settles | Status |
|---|---|---|
| **Hex face, multi-colour print** | `print/3d/hex-test/`: a lumber hex with an inlaid icon and name, and a ladder of text sizes (3 to 6 mm), line widths (0.3 to 1.0 mm) and icons (8 and 12 mm). Print face down. Find the smallest clean text and line, and whether the 0.6 mm white inlay hides the green beneath. | ready to print |
| **Hex face, sticker** | The same hex in one colour with a printed hexagonal sticker, to compare cost, time and look. Needs a one-colour tile and a sticker sheet. | only if the multi-colour test fails |
| **Interlock fit** | Three or more tiles: knob clearance (`CLR`, 0.15 mm), the snap, lifting apart, and whether the joint stays hidden | to print (more tile_body copies) |
| **Corner well and peg** | Three tiles round one corner, with a village, town and city on it: peg clearance (`PEG_CLR`, 0.2 mm), and whether the pieces sit square and stay put | to make (only the village exists) |
| **Settlement pieces** | Whether 10 mm markers seat in the wells, and whether the city's triangle fits a corner with roads beside it | to make |
| **Cube colours and sizes** | Wooden cubes held against the printed hexes, market and charters, to match colours (iron especially), and whether a five reads at a glance beside the ones | to buy |
| **Card print** | Duplex alignment for the harvesters, readable text at 63 × 44 mm, and sleeve fit | to make |
| **Stock market spacing** | Whether a stack of share price markers fits a market cell, and whether the IPO spaces hold the certificates | after the markers are chosen |

## What has a generator today

- **The TTS mod** generates every piece as textures (`tools/gen-art.mjs`, `tools/gen-tts.mjs`).
- **The hex print test** has `tools/print3d/hex-test.scad`.
- **Nothing for print yet:** the paper sheets, the card PDFs, the sticker sheets, the settlement and road models, the sea frame and the bandit.
