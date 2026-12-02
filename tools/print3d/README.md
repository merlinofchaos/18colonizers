# 3D-printed pieces

## The hex print test

`make-hex-test.sh` exports `hex-test.scad` to `print/3d/hex-test/`, one STL per part. Each colour is its own STL. In PrusaSlicer, load the body, then use **Add part** to add the matching inlay to the same object, and give the inlay the second filament.

| File | What it tests |
|---|---|
| `tile_body.stl` + `tile_inlay.stl` | A full-size lumber hex (38 mm edge). It has two 1.5 mm layers: knobs on the right-hand edges of the lower layer and sockets on the left, under the face. There's a third-circle well at each corner, and a 0.6 mm inlaid icon and name. |
| `ladder_body.stl` + `ladder_inlay.stl` | Text at sizes 3 to 6 mm, lines 0.3 / 0.4 / 0.5 / 0.6 / 0.8 / 1.0 mm wide (left to right), and the bread and brick icons at 8 and 12 mm. |
| `village.stl` | A 14 mm village with a seat for a 10 mm marker and a peg for the corner well. It is modelled upside down, so the peg prints without support. |

**Printing the tile face down** puts the colours on the first layers, against the bed, which gives the crispest edges. Use **Place on face** in PrusaSlicer to flip it.

**What to look for:**
- the smallest text and the thinnest line that come out clean
- whether the 0.6 mm inlay is opaque enough (white over dark green is the hard case)
- how the village peg sits in the corner well: one tile gives a third of a well, so try it against the corner by hand
- how the knob looks (a fit test needs a second tile: print two)

**Knobs to turn in `hex-test.scad`:**
- `INLAY`: the depth of the colour
- `CLR`: the socket clearance
- `WELL_R`, `WELL_D`: the corner well's radius and depth
- `PEG_CLR`: the peg clearance
- `T_LOW`, `T_TOP`: the thickness of the two layers

The font is Barlow Semi Condensed Bold, under the SIL Open Font License (`fonts/OFL.txt`).
