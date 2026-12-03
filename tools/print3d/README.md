# 3D-printed pieces

## The hexes

`make-hexes.sh` exports `hexes.scad` to `print/3d/hexes/`: `hex_<good>_body.stl` and `hex_<good>_inlay.stl` for brick, lumber, bread, iron and gold. In PrusaSlicer, load a good's body and inlay together as one multi-part object (they share coordinates), body in the terrain color and inlay in the inlay color (see `print/inventory/3d-print.csv`). The geometry is the passed hex test's.

# 3D-printed pieces

## The sea frame

`make-sea-frame.sh` exports `sea-frame.scad` to `print/3d/sea-frame/`: six sections, `sea_frame_<side>.stl` (east, northeast, northwest, west, southwest, southeast), each 168 mm long. It uses the hexes' geometry (`include <hexes.scad>`), so a change to the knobs, clearance or wells carries over. `part="frame_preview"` shows the whole frame round the island.

## The hex print test

`make-hex-test.sh` exports `hex-test.scad` to `print/3d/hex-test/`, one STL per part. Each color is its own STL. In PrusaSlicer, load the body, then use **Add part** to add the matching inlay to the same object, and give the inlay the second filament.

| File | What it tests |
|---|---|
| `tile_body.stl` + `tile_inlay.stl` | A full-size lumber hex (38 mm edge). It has two 1.5 mm layers: knobs on the right-hand edges of the lower layer and sockets on the left, under the face. There's a third-circle well at each corner, and a 0.6 mm inlaid icon and name. |
| `ladder_body.stl` + `ladder_inlay.stl` | Text at sizes 3 to 6 mm, lines 0.3 / 0.4 / 0.5 / 0.6 / 0.8 / 1.0 mm wide (left to right), and the bread and brick icons at 8 and 12 mm. |
| `village.stl` | A 14 mm village with a seat for a 10 mm marker and a peg for the corner well. It is modeled upside down, so the peg prints without support. |

**Printing the tile face down** puts the colors on the first layers, against the bed, which gives the crispest edges. Use **Place on face** in PrusaSlicer to flip it.

**What to look for:**
- the smallest text and the thinnest line that come out clean
- whether the 0.6 mm inlay is opaque enough (white over dark green is the hard case)
- how the village peg sits in the corner well: one tile gives a third of a well, so try it against the corner by hand
- how the knob looks (a fit test needs a second tile: print two)

**Knobs to turn in `hex-test.scad`:**
- `INLAY`: the depth of the color
- `CLR`: the socket clearance
- `WELL_R`, `WELL_D`: the corner well's radius and depth
- `PEG_CLR`: the peg clearance
- `T_LOW`, `T_TOP`: the thickness of the two layers

## The island pieces

`make-pieces.sh` exports `pieces.scad` to `print/3d/pieces/`:

| File | What it is |
|---|---|
| `village.stl`, `town.stl`, `city.stl` | Settlements, exported upside down (top face on the bed). A 12 mm base, 3.5 mm tall, with a peg for the corner well; a 2.5 mm top round 10.4 mm marker wells (a disc, a stadium, a rounded triangle). |
| `road.stl` | 25 × 6 × 3 mm, square ends. |
| `bandit.stl` | The mod's pawn, 25 mm tall. |
| `marker.stl`, `token.stl` | 10 × 5 mm and 12 × 5 mm discs for the stickers (`MARKER_DISC`, `TOKEN_DISC`). |
| `company_plate.stl` | One company's set: 4 markers and its share price token. Print it once per company, in the company's color. |
| `tokens_plate.stl` | 24 par discs and the round marker, in white. |

Roads fit between two cities on one edge because only the narrow bases sit on the board: 38 mm − 2 × 12 mm leaves 26 mm, and the road runs under the overhanging tops. `pieces.scad` asserts this, and `-D 'part="edge_fit"'` renders two cities and a road on one edge. To change the sizes, edit `BASE_D`, `BASE_H`, `ROAD`, `WELL_D`, `WALL` and `PEG_D`.

The font is Barlow Semi Condensed Bold, under the SIL Open Font License (`fonts/OFL.txt`).
