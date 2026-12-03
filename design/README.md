# The print and play design

The source of every component's look: the artboards of the design canvas (claude.ai), one `.dc.html` file each, plus the canvas layout in `canvas.json`. Each artboard is drawn at its real print size, at 96 px to the inch.

`node tools/expand-design.mjs design/X.dc.html out.html` turns an artboard into a plain HTML page. It runs the artboard's data, unrolls its repeated parts, and fills in its values. The board print files are built from those pages.

When the canvas changes, copy its files back here.
