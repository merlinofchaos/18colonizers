# The rules engine

Plays 18Colonizers without Tabletop Simulator, for bots now and agents later. Numbers come from `data/`, rules from `rules-draft.md`.

- `game.py`: the rules. `question()` says who decides what, `legal()` lists answers, `apply(action)` does one or raises `Illegal` with the reason and changes nothing. A game is its seed, options and actions, and `replay()` repeats it exactly.
- `board.py`: corners, edges, connection, blocking, and the best harvest.
- `bots.py`: `Random`, `Greedy` (with knobs for rushing, hoarding, par), `Mixed` (Greedy with odd moves, for finding crashes).
- `run.py [games] [players]`: many games and the playtest sheet's numbers, several versions of the rules side by side.
- `test_engine.py [games]`: the rules, then whole games with everything checked after every action.

`OPTIONS` in `game.py` has the draft's [CHECK] items as switches. These have no switch, because no alternative is defined: order at the same price (6), final score (8), where B lies (9), looser deals (10), selling shares in operating rounds (11).
