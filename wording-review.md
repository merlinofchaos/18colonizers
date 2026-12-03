# Wording review of the component text (2026-12-02)

Advice from a review of every printed text on the print and play design and the TTS mod, checked against rules-draft.md (release candidate 2). Nothing here is applied yet. Line lengths assume the artboards are at true scale (96 px to the inch, px × 0.75 = pt), so 12 px is the 9 pt minimum.

## Done after opus22 (rules-rc3)

Items 1 to 6 below are done; item 7, publishing the mod, follows the mod wording update.

### The list as it was

1. `data/privates.json`: the decided private texts (below). Remove the "Green or later." / "Brown only." prefixes.
2. Privates count toward the certificate limit until closed, in every phase:
   - `engine/game.py` `certs()`: drop the phase-5 exception
   - rules §10: "From then on none pays and none counts…" becomes "From then on none pays; each still counts toward the certificate limit until it is closed…"
   - `engine/instructions.md`: say that a held private costs a certificate
   - the mod (`tools/stock.lua`) already does this
3. Rules §5, tie order: "further right, then higher, then first to arrive [CHECK]" becomes "further right, then the top of the stack". Add that a token joining an occupied space goes under the stack.
4. Rules §10: drop "Settlers may build the home".
5. Rules: define that a player controls the companies they are president of. The private cards say "a company you control".
6. Rules title: "rules draft 0.2 (first Tabletop Simulator playtest)" becomes "release candidate".
7. Then publish the mod: the private texts, bands and footer are already in tools/gen-art.mjs.

## Errors to fix first (text that contradicts the rules)

1. **Charter build strip, print and TTS: "1 or 2 roads, each"** with brick and lumber. Rules §6: one or two roads cost "one brick and one lumber together". "Each" doubles the price. Use **"1 or 2 roads"**.
2. **Resource market, print footnote: "A company buys only what it builds with, at the pay price."** Rules §5 step 1: "Buy from and sell to the market, as much as you like, before building." "Sells any of its own goods" is also wrong: after the build only the new harvest may be sold.
3. **The TTS charter has three "Private" slots** (gen-art.mjs, harvest.lua `placePrivate`). Rules §10: "Companies can't own or buy privates." The print charter has none; the print should win.
4. ~~Operating order~~ **Not an error.** Equal prices always sit in different columns, so "right-most, then top of stack" is complete. The rules' "then higher" can never decide anything. The designer's wording stands; the rules will be trimmed to match (after opus22).
5. **The private band "Any time".** Highway Team is used before the harvest and Settlers as the company's build; only Windfall, Importer and Unexpected Demand work at any point of the turn. The band means "in any phase": **"Any phase"**.
6. **Bankrupt cells are tagged "closes"** (print and TTS). The rules say bankrupt and mark them **B**; "close" is the privates' verb. Use **"Bankrupt"**.

## Privates: decided (2026-12-02)

No card back text: the rules say that privates belong to players. Two templates: "Close during the turn of a company you control" for privates usable at any point of the turn, and "Close during the build phase of a company you control" for the build privates. Build effects are "at no cost" and "within your network".

| Private | Text |
|---|---|
| Windfall | Close during the turn of a company you control. Move 1 good from the market stock to that company, or to another company with a marker on the board if its president agrees. |
| Importer | Close during the turn of a company you control. Give that company, or another company with a marker on the board if its president agrees, any 2 goods from the supply. |
| Unexpected Demand | Close during the turn of a company you control. Remove up to 10 goods of your choice from the market stock and return them to the supply. |
| Highway Team | Close during the build phase of a company you control. Lay 2 roads connected to your network at no cost, one after the other. The company still makes its build action. |
| Settlers | Close during the build phase of a company you control. Build a village within your network at no cost. This counts as the company's build action. This may be the company's initial village. |
| Migration | Close during the build phase of a company you control. Upgrade a village within your network to a town at no cost. This counts as the company's build action. |
| Population Explosion | Close during the build phase of a company you control. Upgrade a town within your network to a city at no cost. This counts as the company's build action. |

On the canvas now. **Data (`data/privates.json`, read by the engine and the AI players) and the mod wait for opus22 to finish.**

## Privates: the review's options (superseded by the table above)

**Band:** "Any time" / "Green or later" / "Brown only" → **"Any phase" / "From green" / "From brown"**. These use the rules' own wording for upgrades ("from green", "from brown").

**Footer:** "Pays each OR, until phase 5" → **"Pays each OR before phase 5"**. This removes the doubt about phase 5 itself.

**Card back (new):** "Owned by a player, never a company. Used once, in a company's turn, by its president: their own, or another player's if the owner agrees."

For each private, A is as short as possible and B is a little longer but harder to misread. Every option says "market", not "resource market".

| Private | Now | A | B |
|---|---|---|---|
| Windfall | Close it to take 1 good from the resource market's stock and give it to a company. | Close: move 1 good from the market stock to a company. | Close in a company's turn: move 1 good from the market stock to that company, or to another company with a marker on the board if its president agrees. |
| Importer | Close it to give a company any 2 goods, from outside the market. | Close: give a company any 2 goods from the supply. | Close in a company's turn: give that company, or another with a marker on the board if its president agrees, any 2 goods from the supply, not the market. |
| Unexpected Demand | Close it to remove up to 10 goods, of any mix, from the resource market's stock. | Close: remove up to 10 goods, any mix, from the market stock. | Close in a company's turn: remove up to 10 goods of your choice, any mix, from the market stock. They leave the game and nobody is paid. |
| Highway Team | Close it to lay 2 roads for free, beside the company's build. | Close: lay 2 free roads, as well as the company's build. | Close before the harvest: the company lays 2 free roads, one after the other, connected to its network. It still makes its build. |
| Settlers | Close it to build a village for free, as the company's build. | Close: the company's build is a free village. | Close: the company's build is a free village (no goods), placed by the usual rules. It may be its home. |
| Migration | Close it to upgrade a village to a town for free, as the company's build. | Close: the company's build is a free upgrade, village to town. | Close: the company's build upgrades a village to a town with no goods. The usual rules apply, and a town must be left in the supply. |
| Population Explosion | Close it to upgrade a town to a city for free, as the company's build. | Close: the company's build is a free upgrade, town to city. | Close: the company's build upgrades a town to a city with no goods. The usual rules apply, and a city must be left in the supply. |

**Fit:**
- On the print card, every B option fits.
- On the landscape TTS card (about 4 lines of 33 characters), the B options over about 130 characters won't fit at the current size. Use A in TTS, or set the text at 30 px.

**Data:** in privates.json, four texts begin with "Green or later." or "Brown only.", which gen-art.mjs strips with a regex. Remove the prefixes from the data, since the band comes from `from`, and drop the regex.

## Charter

| Now | Proposed | Why |
|---|---|---|
| "Charter · TW · floats at 60%" | "TW · Floats at 60% · Treasury 10× par" | adds full capitalisation (§3) |
| "Harvesters go above this charter" | "Harvesters go above" | shorter |
| harvester limit table | keep; add "At the limit, buy none. Over it after a phase change: discard at once." | the discard rule is missing |
| TTS "· limit 1–3: 4 · phase 4: 3 · 5–8: 2" | the print table, or "Limit: phases 1–3: 4 · phase 4: 3 · phases 5–8: 2" | mixed formats; print wins |
| "Goods held" / "Yellow: 3 Green: 5 Brown: 7" | "Storage" / "Yellow 3 · Green 5 · Brown 7" | the rules' term; TTS "Store" too |
| "At the end of the company's turn, any goods beyond these spaces go to the market unpaid." | "End of its turn: goods over the limit, its choice, go to the market unpaid." | shorter; adds "its choice" |
| the slot fee note | a fifth build in the strip: "Open slot · village $40 · town $100 · city $200, split among the companies there (none: bank)" | it is a build; adds "split" (TTS placement, print wording) |
| markers row | add "1 per settlement. Home: first build, first OR: a coastal village; from green also an open slot or an upgrade." | missing (§3, §6) |
| "Home" at 11 px | 12 px or more | below 9 pt |
| "1 or 2 roads, each" | "1 or 2 roads" | error 1 |
| "Village to town" / "Town to city" | add "· from green" / "· from brown" | missing phase limits |
| (none) | "Missing goods: buy at the pay price, or import at $60 if the market has none." | missing (§6) |

## Certificates

Clear and correct; no change.

## Harvesters

"Permanent" → **"Never rusts"**, matching "Rusts in phase 4". Everything else checks out against §8.

## Stock market

| Now | Proposed | Why |
|---|---|---|
| round note (11 px) | "After each SR, put the round marker on the OR of the phase's colour. Move it left after each OR." (12 px or more) | clearer; "15 mm" is a production note |
| phase headers "Cost · Count · Limit · Store · ORs · Rusts" | "Price · Copies · Limit · Storage · ORs · Rusts" | the rules' terms |
| phase note | "Bought in order; the first of a row starts its phase. Two-sided cards: choose a side when buying. Phase 3: towns, homes in open slots or by upgrade. Phase 5: cities; privates stop paying." | missing information (TTS already has towns and cities) |
| "Key · markers needed to enter" | "Price caps · to enter, a company needs markers in" | names the caps |
| "$200 3 towns or cities, 1 a city" | "… at least 1 a city" | the rules' "at least" |
| "Yellow zone: not counted toward the limit" | "Yellow: these shares don't count toward the certificate limit" | which limit |
| "Pays $0" | "Pays $0 or withholds" | the common case |
| "Pays the price" / "Pays twice the price" | add "or more" | "the price" alone reads as exactly |
| "Each share sold · down 1" | add "(paid at the price before the sale)" | §4 |
| (none) | "Left at the left edge: down 1 instead" | §4 |
| "A company short of a cap stops before it." | "Short of a cap: stop below it; the rest of the move is lost." | matches the rules |
| players table "Cash · Limit" | "Cash · Cert limit" | "Limit" means something else in the phase table |
| "Privates count until phase 5." | "Privates count before phase 5. Max 60% of a company outside yellow. Bank $12,000." | missing (§4) |
| cell tag "closes" | "Bankrupt" | error 6 |
| the bank pool text | "Bought at the market price. Pool shares pay their dividend to the company. Max 50% of a company." | "Market shares" sounds like the goods market; adds the pool limit |
| "IPO" | "IPO · bought at par · pays nothing" | missing (§4, §5) |
| "par" tag at 11 px | 12 px or more | below 9 pt |

## Resource market

| Now | Proposed | Why |
|---|---|---|
| "$60 a good, unlimited, when the market has none of that good" | "$60 each, unlimited, only when that good's stock is empty" | clearer |
| "companies pay $52" on every row | one header "Companies pay", then "$52" | removes 6 repeats |
| "$52" beside "40" | both bare, or both with $ | one row, two formats |
| the footnote on the numbers | "Spaces show what a company receives; the row label, what it pays. A cube of each colour marks its price. Dashed: starting price." | shorter; explains both numbers |
| "1 · Export", "2 · Move" | number them 2 and 3 after "1 · Turn the share price tokens face up", or drop the numbers | the rules number these steps |
| "Goods leave the game, as many as the stock holds up to the number shown." | "Remove that many (all, if fewer). They leave the game." | shorter |
| "hold" | "stay" | the same word as the stock market |
| "A company buys only what it builds with…" | "Trade before the build: buy at the pay price, sell at the receive price, any amount. Prices don't move until the end of the OR. After the harvest, only new goods may be sold." | error 2 |
| "start" at 11 px | 12 px or more | below 9 pt |

## Tokens and hexes

The text is fine. Call the share price disc the **price token** everywhere, since "marker" is the company marker that caps count.

## Consistent vocabulary

- **OR, SR:** always abbreviated on components.
- **Market:** "market" on cards, "market stock" for the cubes in it, "Resource market" only as the board's title.
- **Supply:** goods and pieces not in play.
- **Storage:** retires "Store" and "Goods held".
- **Unpaid:** one word for goods that leave for nothing.
- **Bankrupt:** for companies; "close" for privates only.
- **Pool shares:** never "market shares".
- **Price:** for harvesters, not "cost".
- **Limits:** always say which one.
- **Stay:** for "no move", on both boards.
- **Marker and price token:** "marker" is the company marker, "price token" the share price disc.
- **Phases:** numbers where the effect is per harvester, colours where it is per colour. Lower-case colours in prose.
- **Money:** "$40" in labels; bare numbers inside grids.

## Missing from the components

1. A turn summary: Trade → Build → Harvest → Sell new goods and pay or withhold → Buy harvesters (forced if none) → Storage.
2. The harvest rule.
3. Dividends: all or nothing, a tenth per share rounded down, pool shares pay the company.
4. A stock round summary.
5. The game end, which appears on no component.
6. The order of payment in a forced purchase.
7. Tokens missing from the print sheet: the round marker, phase marker, priority marker and bandit.
8. Text below 9 pt: "Home", the stock market notes, the "par" and "bankrupt" tags, and "start".
9. ~~The home question~~ Settled by the designer: "home" only names the obligatory first build. Once a marker is on the board, no rule refers to the home, so any build private applies to that build as to any other.
