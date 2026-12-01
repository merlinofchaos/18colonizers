# The rules engine

Plays 18Colonizers without Tabletop Simulator, for bots now and agents later. Numbers come from `data/`, rules from `rules-draft.md`.

- `game.py`: the rules. `question()` says who decides what, `legal()` lists answers, `apply(action)` does one or raises `Illegal` with the reason and changes nothing. A game is its seed, options and actions, and `replay()` repeats it exactly.
- `board.py`: corners, edges, connection, blocking, and the best harvest.
- `bots.py`: `Random`, `Greedy` (with knobs for rushing, hoarding, par), `Mixed` (Greedy with odd moves, for finding crashes).
- `run.py [games] [players]`: many games and the playtest sheet's numbers, several versions of the rules side by side.
- `test_engine.py [games]`: the rules, then whole games with everything checked after every action.

`OPTIONS` in `game.py` has the draft's [CHECK] items as switches. These have no switch, because no alternative is defined: order at the same price (6), final score (8), where B lies (9), looser deals (10), selling shares in operating rounds (11).

## Matches with Claude

- `view.py`: the game as text: the rules (from the draft, without its notes to the designer), the island, the table, the question.
- `seats.py`: who can sit: a bot, a person at the terminal, or Claude through `claude -p`. Claude gets no tools, files, settings or memory, runs in an empty folder, and every `ANTHROPIC*` and `CLAUDE*` variable (but the config folder) is taken out, so a key can't turn it into paid use. A run refuses to start unless the sign-in is a claude.ai plan.
- `match.py`: the runner. Plans are tried on a copy first; three bad answers and the Greedy bot answers instead. Everything is saved after each decision, so a match can be stopped and gone on with. It makes **no calls** unless given `--calls`.
- `test_match.py`: all of that with stand-ins for claude. No model is called.

```
python3 engine/match.py new first --seats haiku,greedy,greedy,greedy --effort low
python3 engine/match.py prompt first      # what would be sent
python3 engine/match.py run first --calls 20
python3 engine/match.py show first
touch engine/matches/first/STOP           # pause before the next call
```

Matches and notebooks aren't in git. A match can't go on once the rules, the engine or the data have changed.
