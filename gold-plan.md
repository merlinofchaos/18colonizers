# Planned: Gold replaces Meat

Decided, not yet implemented. Moves the goods further from Catan's and fits the subtitle: companies can race to exploit
the island's gold, at the cost of a good that builds little.

## Economy

Gold takes Brick's place as the rare good, and Brick takes Meat's place as the common one.

| Good | Hexes (with spares) | Start price | Starting stock |
|---|---|---|---|
| Brick | 5 (6) | $15 | 9 |
| Gold | 3 (4) | $25 | **0** |

Brick, the most common good, starts with 9: enough that most companies get their first road and village without
importing, while one or two may have to, which makes the opening a race for position. (Bots: 9 instead of 7 cuts
Brick imports in ORs 1-4 from 3.8 to 2.8 a game; the green-phase shortage in ORs 5-8 stays, about 5 a game.)

Gold starts with no stock. Nothing needs it early, so its price climbs at once, which makes it a strong early harvest
to pay out with. If every company chases it, its price falls.

| Build | Cost now | New cost |
|---|---|---|
| Road | Brick, Lumber | Brick, Lumber (no change) |
| Village | Iron, Bread, Meat | Iron, Bread, Brick |
| Town | Lumber, Brick, Bread, Meat | Lumber, Brick, Bread, Gold |
| City | 2 Iron, 2 Meat, Bread | 2 Iron, Brick, Gold, Bread |

Standard order, on the resource market and everywhere else: **Brick, Lumber, Bread, Iron, Gold**, by rarity. The
starting prices then step up across the market: $15, $20, $20, $25, $25.

Watch in testing: Brick is now in every road and settlement (roads peaked at 32 in playtests), and Gold only in towns
and cities.

## Colors

Chosen from the samples (option C): https://claude.ai/artifact/UDCeXCsqbr5T4DnySb3TiW

| Good | Color | Icon/inlay ink | Label ink | Filament |
|---|---|---|---|---|
| Gold | #F7C700 bright gold | #7A5C00 | #2A2003 | bright yellow PLA |
| Bread | #AE875C toasted brown | #F0DEC4 | #FFFFFF | light brown or khaki PLA |

Brick red (#A8452F) stays. A darker crust brown for Bread was liked but came too close to Brick.
Meat's pink is retired. Gold gets a nugget icon (Iron's icon is already an ingot):
`M4 16l2.5-6.5L12 6l5.5 2.5L21 15l-3.5 4.5h-11z`.

## Testing

The economy is under test with Meat standing in for Gold: `engine/changes/gold.json` overrides the numbers per match
(`python3 engine/match.py new NAME --changes engine/changes/gold.json`), and `rules-draft.md` describes it for the AI
players. `data/goods.json` keeps the current numbers until this is decided. Matches: gold1, gold2 (both with Brick stock 7, set before it went to 9). `rules-draft.md` still says 7: change it to 9
once those two are over.
`python3 engine/run.py` compares the two economies with bots.

## What changes when implemented

- Data: `data/goods.json` (ids, names, colors, tiles, start, stock, recipes).
- Engine: `engine/board.py`, `engine/instructions.md`, `engine/test_engine.py`, `engine/test_match.py`. Check that old
  match replays survive the rename.
- Art: `tools/lib.mjs` (GOODS_ART, ICONS); the design canvas (`Main`, `Hexes`, `Charter`, `ResourceMarket`, the player
  aid's cost icons); rerender boards and print PDFs; `tools/collect-print.sh`.
- 3D print: `tools/print3d/hexes.scad` (NAMES, COLORS), `make-hexes.sh`; regenerate hex bodies and inlays; cube plates;
  `print/inventory/3d-print.csv`. Reprint Gold and Bread hexes and cubes.
- Mod: `tools/gen-art.mjs`, `tools/gen-tts.mjs`, `tools/test-harvest.lua`; then `node tools/gen-tts.mjs --install`.
- Text: `rulebook/rulebook.md` (setup stock table, harvest and bandit examples, resource variance hex mix),
  `tools/gen-figures.mjs` (harvest, bandit, end-of-OR market), `rules-draft.md`, `STYLE.md` (standard order),
  `components.md`, the playtest sheet.
- Rerun the economy model (`model/market.py`) on the new numbers.
