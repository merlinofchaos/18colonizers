# 18Colonizers: component inventory

Everything a physical copy needs, with the counts the rules and playtests call for. Each item has a **status**:
- **designed:** on the print and play design canvas
- **to design:** not drawn yet
- **to make:** no generator or print file yet
- **to test:** made but not proven

Counts are for 3 to 5 players.

## The island

| Piece | Count | Spec | Status |
|---|---|---|---|
| Terrain hexes | 19: lumber 4, bread 4, meat 5, brick 3, iron 3 | Pointy-top, 38 mm edge (65.8 mm flat to flat). Two 1.5 mm layers. The lower layer has a knob centred on each right-hand edge and sockets on the left, hidden under the face. A third-circle corner well at each corner (6 mm across, 1.2 mm deep). The face shows the terrain colour, icon and name. | designed; to test (see Tests) |
| Spare hexes | 1 of each good, 5 | For replacements and other island shapes later | to make |
| Sea frame | 6 sections | One per side of the island. Left sections carry knobs and go down first; right sections carry sockets and go down last. The frame supplies the outer third of each coastal corner's well. Sea colour, nothing that depends on the deal. | to design |

## On the island

| Piece | Count | Spec | Status |
|---|---|---|---|
| Villages | 12 | A disc round one marker well, with a peg underneath for the corner well. The rules don't limit villages; playtests never used more than 7 at once. | designed (shape); to make |
| Towns | 6 | A stadium round two marker wells, with a peg. The rules fix 6. | designed (shape); to make |
| Cities | 3 | A rounded triangle round three marker wells, with a peg. The rules fix 3. | designed (shape); to make |
| Roads | 30 | Generic, about 25 × 6 mm, to sit along an edge between the settlement pieces. The rules don't limit roads; playtests never used more than 24. | to design |
| Company markers | 32, 4 per company | 10 mm discs in company colour, with symbol and ID | designed (Tokens); to make (stickers, or printed discs) |
| Bandit | 1 | Pawn, for the variant | to make (the mod has a shape) |

## Markers for the boards

| Piece | Count | Spec | Status |
|---|---|---|---|
| Share price markers | 8 | One per company, stackable (a tie goes to the top of the stack). 12 mm disc (larger than the 10 mm company markers, so they never mix) in company colour, **double-sided**: flipped once the company has operated this OR, and flipped back at the start of the next. Stickers on the model of the 1889 sticker set. | to make |
| Par discs | 24: eight each of 65\|70, 75\|80, 90\|100 | 12 mm discs, double-sided, one par on each face ("PAR" over the value). A company's disc sits on the par spot beside its IPO space, flipped to its par, so the IPO price is shown where shares are bought. Eight of a pair covers every company choosing it. | designed |
| Round marker | 1 | 15 mm disc or cylinder. The track counts down: OR 3 → OR 2 → OR 1 → SR. | designed (track) |
| Phase marker | 1 | Marks the row of the phase chart | to make |
| Priority marker | 1 | Shows who has priority in the stock round | to design |

## Goods

| Piece | Count | Spec | Status |
|---|---|---|---|
| Goods cubes, ones | 125, 25 of each good (plus 1 each for the price marker) | 8 mm wooden cubes: brick red, lumber green, meat pink, bread yellow, iron black | buy |
| Goods cubes, fives | 40, 8 of each good | A larger cube (12 mm or so) worth 5 goods, mostly for the market's stock bins, which have held 20 to 30 of a good late in the game. The engine sets no limit on goods; ones and fives together hold 65 of each. | buy; size to test |
| Goods price markers | 5 | A spare one-good cube of each colour on the resource market track | decided |

The rules' parts list (section 2) says "Goods are counted, not pieces". That dates from before the cubes, when goods were only tallies, and will be replaced with the cubes once the current playtest ends (the rules can't change mid-match).

## Cards

| Card | Count | Size | Status |
|---|---|---|---|
| Share certificates | 72: 8 companies × (1 president + 8 shares) | 63 × 44 mm, landscape | designed |
| Harvesters | 35: 1 ×8, 2/1+1 ×4, 2+1 ×4, 3+1/2+2 ×2, 3+2/2+3 ×3, 4+2/3+3 ×2, 4+4 ×12 | 63 × 44 mm. Printed duplex: double-faced cards carry one face per side, single-faced cards the same face on both sides. The 4+4 is unlimited in the rules; 12 has always been enough. | designed |
| Privates | 7 | 63 × 88 mm (poker) | designed; the wording pass is still to do |
| Card backs | for the privates, and the certificates if they're printed singly | sea blue, "18Colonizers" | designed (harvester back) |

## Boards and sheets

| Item | Count | Size | Status |
|---|---|---|---|
| Stock market | 1 | Tabloid, 11 × 17 in. Grid with cap bands, yellow zone and par spaces. Under the staircase: the phase chart, round track, key, price moves, and cash and certificate limits. On the right: eight IPO spaces at card size, each with a par disc spot, and the bank pool. | designed |
| Resource market | 1 | Letter. Price tracks, stock bins, import price, exports by phase, price moves. | designed |
| Charters | 8 | Half letter. Treasury, harvester limit, 7 storage spaces by phase, markers, slot fees, build costs. Harvesters lie above the charter. | designed |
| Rules | 1 | | rules-draft.md; layout to do |
| Player aid | 5 | Turn order and the operating steps on one card or sheet | to design |
| Bandit variant aid | 1 | | to design |

## Money

**Poker chips, not part of the set.** The bank holds $12,000. The rules should say what a chip set needs: about $12,000 in all, including $1s, since payouts are whole dollars per share.

## Tests before committing to a method

| Test | What it settles | Status |
|---|---|---|
| **Hex face, multi-colour print** | `print/3d/hex-test/`. A lumber hex with an inlaid icon and name, plus a ladder of text sizes (3 to 6 mm), line widths (0.3 to 1.0 mm) and icons (8 and 12 mm). Print face down. Check the smallest clean text and line, and whether the 0.6 mm white inlay hides the green beneath. | ready to print |
| **Hex face, sticker** | The same hex printed in one colour (or in grey), with a printed hexagonal sticker on the face. Compares cost, time and look with the multi-colour print. Needs a one-colour tile STL and a sticker sheet. | to make |
| **Interlock fit** | Three or more tiles: knob clearance (`CLR`, 0.15 mm), the snap, lifting apart, and whether the joint is hidden | to print (more tile_body copies) |
| **Corner well and peg** | Three tiles round one corner, with a village, town and city on it: peg clearance (`PEG_CLR`, 0.2 mm), and whether the pieces sit square and stay put | to make (only the village exists) |
| **Settlement pieces** | Whether 10 mm markers seat in the wells, and whether the city's triangle fits a corner with roads beside it | to make |
| **Cube colours and sizes** | Wooden cubes held against the printed hexes, market and charter, to match colours (iron especially). Whether a five-cube reads at a glance beside the ones. | to buy |
| **Card print** | Duplex alignment for the harvesters, readable text at 63 × 44 mm, and sleeve fit | to make |
| **Stock market spacing** | Whether a stack of share price markers fits a 16 × 15 mm cell, and whether the IPO spaces hold certificates | after the markers are chosen |

## What has a generator today

- **The TTS mod** generates every piece above as textures (`tools/gen-art.mjs`, `tools/gen-tts.mjs`).
- **The hex print test** has `tools/print3d/hex-test.scad`.
- **Nothing for print yet:** the print and play sheets, the card PDFs, the settlement and road models, and the sea frame.
