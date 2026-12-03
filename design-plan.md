# Design plan

Companion to `ideas.md`, which is unchanged. Status values: **OPEN**, **PROPOSED** (a recommendation awaiting the designer), **DECIDED**.
Decided items are in the log at the end. Everything else is open. No components until Stage 5.

## What the game is

An 18xx in which companies colonize an island and earn money by harvesting goods and selling them into a market they all share.
The resource market does the job that route values do in other 18xx, and harvesters do the job of trains.
A rule belongs if it supports one of these:

1. No randomness after setup.
2. Equipment goes obsolete, and a president can be hurt by that.
3. Goods prices come from what the players produce and consume.
4. Companies must keep expanding to stay alive.
5. Players can manipulate the goods market, against each other and for profit. A manipulation should be strong, visible and answerable, never automatic or crippling. Limit how far one goes rather than forbidding it.

## What the numbers say

Computed from board geometry, assuming Catan's spacing rule (no two towns on adjacent corners), which `ideas.md` doesn't state.

| Board | Corners | Corners touching 3 / 2 / 1 hexes | Most towns possible | Typical when filled haphazardly | Edges |
|---|---|---|---|---|---|
| 19 hexes | 54 | 24 / 12 / 18 | 27 | about 22 | 72 |
| 30 hexes | 80 | 42 / 16 / 22 | 40 | about 32 | 109 |
| 37 hexes | 96 | 54 / 18 / 24 | 48 | about 38 | 132 |

"Haphazardly" is the mean of 2,000 random fills. Real players will land somewhere between it and the maximum.

**A. Land is no longer the bottleneck (superseded twice).** The slot model replaces owned towns. One build action per OR and two edges between sites give: village OR 1, road, road, village OR 4, road, road, village OR 7. The 22 to 27 sites become 44 to 54 slots when all are towns and 66 to 81 when all are cities. What is scarce now is *good* slots and *reachable* slots.

A company has 3 markers at OR 7 and 4 (the proposed limit) at OR 10 if it only builds villages. Buying a slot also uses the build action, but skips the roads.

With a limit of 4, eight companies place at most 32 markers. The 19-hex island has at most 12 non-adjacent three-hex corners, worth 12 / 24 / 36 slots as villages / towns / cities. Demand for the best corners roughly matches supply in brown and exceeds it before. That is good scarcity.

**B. Goods: short early, flooded late.** Earlier output tables were wrong: they treated Y as goods per site. Y is *additional* (designer). Two readings remain:

- *Total:* the machine makes X + Y goods, the Y extras spread over its X sites.
- *Per site:* each of X sites makes 1 + Y goods.

Goods at all villages / towns / cities (bonus 0 / 1 / 2 per site):

| Machine | Total | Per site |
|---|---|---|
| 1 | 1 / 2 / 3 | 1 / 2 / 3 |
| 1+1 | 2 / 3 / 4 | 2 / 3 / 4 |
| 2 | 2 / 4 / 6 | 2 / 4 / 6 |
| 2+1 | 3 / 5 / 7 | 4 / 6 / 8 |
| 3 | 3 / 6 / 9 | 3 / 6 / 9 |
| 2+2 | 4 / 6 / 8 | 6 / 8 / 10 |
| 3+1 | 4 / 7 / 10 | 6 / 9 / 12 |
| 4+1 | 5 / 9 / 13 | 8 / 12 / 16 |
| 3+2 | 5 / 8 / 11 | 9 / 12 / 15 |
| 4+2 | 6 / 10 / 14 | 12 / 16 / 20 |

Under *total* every double-sided pair in ideas.md is equal at villages (2 and 1+1, 2+1 and 3, 2+2 and 3+1, 4+1 and 3+2).

Crude flow, 8 companies starting 3 at OR 1 then one every 2 ORs, one machine each, guessed phase dates, everyone's sites fully upgraded on schedule, total reading, goods made minus goods built with: OR 1-4: -12, -3, -7, -7. OR 5-8: +2, +11, +3, +14. OR 9-12: +16, +31, +41, +51. OR 14: +65. Per-site is worse late (+103). It overstates late output, but the shape is clear: yellow needs imports, and the old export proposal of 5 / 10 / 15 goods per OR is too small late.

Late game, producers outgrow consumers, and once the land is full the only remaining consumption is upgrades and then export. Every price would sink. Export has to grow steeply by phase, or something permanent has to eat goods.

**C. (Withdrawn.)** Y is additional, so a 1+2 already uses all three hexes of a corner.

**E. Early companies take the best sites (designer).** Late companies start at a port with the good corners gone. Two existing choices already soften this: shared roads give a late company a free network, and hex use per company (1.6) lets it harvest a good hex others use. Neither gives it a *corner*. Resolved by 1.8, 1.9 and 3.5.

**D. Extra stops get more bonus.** At equal X+Y, the higher-X side of a pair gains more from towns and cities but needs more markers and more connections.

**F. The upgrader's gift.** A higher site pays its bonus to every company there, so upgrading also helps the rivals already present. What the upgrader gets in exchange is the free marker.

## Contradictions and gaps in ideas.md

1. **Bankruptcy undercuts president liability.** A company that can't buy a harvester sells its goods, then goes bankrupt. The president pays nothing, though the introduction says obsolescence exists so liability matters.
2. **(Resolved.)** A bare number has Y = 0.
3. **Two machines are called "2":** one yellow (rusted by 2+1/3) and one green (rusted by 2+2/3+1), yet the green 2 rusts only 1. Brown rusting needs restating by machine.
4. **The example 1+3** makes more than a corner can give under "additional". It probably meant 1+2.
5. **The price-down test is reversed.** It should read *over* the high supply threshold.
6. **"Purchased or bought"** should presumably read "produced or bought".
7. **The green city limit** could mean one upgrade per OR or one city in total. The base rule already says one town *or* one upgrade, so green and "brown not limited" may be per-company totals.
8. **Harvesting conflicts:** "cannot produce from a hex that has already produced" doesn't say whether that applies per company or across all companies. Across all makes operating order decisive.
9. **Selling before the dividend dodges the withholding penalty.** Keep goods this OR, sell them into treasury next OR. That may be fine, but the stock rule must say what a zero payout does.
10. **Missing:** game end, player count, bank, float, certificate limit, starting cash, operating order, what moves share price, storage limits, what a port does besides start a company, and privates (listed as components, not defined).

## Decisions, in dependency order

### Stage 0: Identity

| # | Question | Recommendation |
|---|---|---|
| 0.1 | Name | **DECIDED:** 18Colonizers. |
| 0.2 | How far from Catan | **DECIDED in part:** own name, goods, recipes close in flavor but not identical (the road is the same), hexagon island of 19 with variants, no ports, dice, number tokens or desert. Own art, names and company identities to come. No Catan or 18CTN art, company names or layouts. |
| 0.3 | Player count | **DECIDED:** 3 to 5, all 8 companies at every count, as 1830 does. 3 players may be a weak count. |

### Stage 1: The spine (everything else depends on these)

| # | Question | Recommendation |
|---|---|---|
| 1.1 | President liability | **DECIDED:** the president pays the shortfall, selling all sellable shares if needed. If that still isn't enough, the company goes bankrupt and the president keeps the cash. The game continues. **DECIDED:** the failing company's own shares can't be sold in this sale, so they can't be dumped before they become worthless. |
| 1.2 | Capitalization | **DECIDED:** full cap, float at 60%. Lowest par stays $60 for now. |
| 1.3 | Ownership | **DECIDED:** roads and settlements are both generic. Companies hold only markers in slots. |
| 1.4 | Blocking | **DECIDED:** any full site blocks, villages included. Upgrading opens a slot. Watch: upgrades wait for green, so a yellow block is permanent until then, and the upgrader normally fills the new slot, so it clears the way for the upgrader rather than for everyone. |
| 1.5 | Which sites can a company harvest? | Only ones holding its marker. |
| 1.8 | Build action | **DECIDED:** one per OR: a road, a village, an upgrade, or buying an open slot. Towns from green, cities from brown. Upgrading gives a free marker. One marker per company per site, so upgrading a site you're in leaves the slot open. PROPOSED: needs a connection unless it's the company's home. |
| 1.9 | Buying an open slot | **DECIDED (starting values):** it is the build action, paid in money: $40 village, $60 town, $100 city. |
| 1.10 | Marker limit | **DECIDED (tentative):** 4. Open: whether the fourth is enough, since a 4+x machine needs all four connected with no blocks. |
| 1.6 | Hex use | Once per company per OR, not globally. Competition then happens through the market and through sites. |
| 1.7 | Game end | **DECIDED:** bank of $12,000 breaks, finish the set. No ceiling. Review in playtesting. |

### Stage 2: The goods economy

| # | Question | Recommendation |
|---|---|---|
| 2.1 | Goods | **DECIDED:** brick, lumber, meat, bread, iron. Road brick + lumber; village iron + bread + meat; town lumber + brick + bread + meat; city 2 iron + 2 meat + bread. Brick and iron scarce. PROPOSED tiles on 19 hexes: meat 5, lumber 4, bread 4, brick 3, iron 3. |
| 2.2 | Exports | **DECIDED:** dollar budget per good, per phase, spent only at or below a price ceiling, so exports stop when a good is dear and resume when it is cheap. Trial numbers: yellow $20 up to $15; green $60 up to $20; brown $150 up to $25. The ceiling must sit mid-ladder: an earlier trial ceiling of $35 of $40 kept prices pinned high. |
| 2.3 | Price movement | One step per OR by thresholds, as you have it. Selling doesn't move price within an OR, which keeps the math short at the table. |
| 2.4 | Prices | **DECIDED:** companies receive round numbers, 10 / 15 / 20 / 25 / 30 / 35 / 40, and pay 13 / 20 / 26 / 33 / 40 / 46 / 52. Import is $60, slightly above the top price so players don't leave goods on the market. |
| 2.5 | Storage | **DECIDED:** 3 / 5 / 7 goods in yellow / green / brown, checked only at the end of a company's own turn, by the limit in force then. The excess goes to the market, unpaid. A turn's steps keep their order, so goods can't be sold to the treasury after harvesting. |
| 2.6 | Revenue rounding | Pay per share, rounding down, remainder to treasury. |
| 2.7 | Village / town / city | **DECIDED:** three levels, with 1 / 2 / 3 slots. Bonus 0 / 1 / 2 as in ideas.md (PROPOSED). |

### Stage 3: Companies, stock and harvesters

| # | Question | Recommendation |
|---|---|---|
| 3.1 | Stock market | **DECIDED:** 1889's, plus a $60 par and a bankruptcy zone on the left. Yellow zone kept. Bank $12,000 (designer gave $10,000 or $12,000). Certificate limit as 1830's. |
| 3.2 | Share price movement | **DECIDED:** total paid out $0: left. Less than the share price: stay. At least the share price: right. At least twice the share price: right twice. (Boundaries read as "at least".) |
| 3.3 | Company count | **DECIDED:** 8 at every player count. Every piece pairs color with a symbol. |
| 3.4 | Harvester roster | **DECIDED:** as built. X+Y goods for the whole machine, plus 1 per town or 2 per city visited. 1; 2 / 1+1; 2+1; 3+1 / 2+2; 3+2 / 2+3; 4+2 / 3+3; 4+4. |
| 3.9 | Harvester limit | **DECIDED:** 4, dropping to 3 partway through green and 2 in brown. A "1" can be used twice on a port site (two hexes). PROPOSED: the drop to 3 comes with the second green harvester. |
| 3.10 | Bonus when two harvesters use one site | **DECIDED:** per harvester. Each harvester collects the bonus of every site it visits. Two 4+2s on four cities make 28. |
| 3.8 | Harvester prices | **DECIDED as the test set:** 1 $80; 2 / 1+1 $150; 2+1 $250; 3+1 / 2+2 $330; 3+2 / 2+3 $550; 4+2 / 3+3 $650; 4+4 $800. |
| 3.11 | Last rusting machine (3+1 / 2+2) | **DECIDED:** rusts when the first 4+4 is bought. No harvester export: players must supply the pressure. |
| 3.12 | Copies and ranks | **DECIDED for testing:** 6 / 4 / 3 / 2 / 3 / 2 / unlimited. Ranks: 1 in yellow; 2 / 1+1, 2+1, 3+1 / 2+2 in green; 3+2 / 2+3, 4+2 / 3+3, 4+4 in brown. Green starts at the first 2 / 1+1, with towns, slot homes and private sales. Rusting: 2+1 rusts 1, 3+1 rusts 2 / 1+1, first 3+2 rusts 2+1, 4+4 rusts 3+1 / 2+2. |
| 3.13 | ORs per set | **DECIDED:** 1 / 2 / 3 in yellow / green / brown. |
| 3.5 | Start | **DECIDED:** no ports. A new company's home is a village on any legal edge-of-island corner. From green, also an open slot or an upgrade. Normal price, uses the build action. Operating order decides who picks first. |
| 3.6 | Liquidation | **DECIDED:** no auction. Markers come off the board, which reopens slots. A closed company may be parred again later. PROPOSED: goods and cash to the bank, shares worthless, settlements and roads stay. |

### Stage 4: Optional systems (leave out of the first test)

| # | Question | Recommendation |
|---|---|---|
| 4.1 | Robber | Leave out at first. If interaction proves thin, try the SR bribe as a blocker, under its own theme. |
| 4.2 | Privates | **DECIDED:** six, 1830 style: income only; importer (close for 2 goods of choice); roads (close for 2 free roads); builder (close for a free village-to-town upgrade); one with a 10% share; one with a president's certificate that sets par and closes at that company's first harvester. Faces and payments PROPOSED as 1830's ($20 to $220). Details in `rules-draft.md`. |
| 4.3 | Port trade benefits | Leave out, unless ports need differentiating. |
| 4.4 | "Produce or build" survival rule | Leave out. 1.1 and the land race already push expansion. |

### Stage 5: Build

1. Short rules draft from the decided items.
2. Spreadsheet or script model of one company's cash and the whole market across phases. Tune prices and export here first, before anything is printed.
3. Paper prototype: plain tokens, no art.
4. Components, using the 18Dragon pattern: JSON masters in `data/`, generators in `tools/`, output in `print/`. Reusable there: `cardkit.mjs`, certificate, charter and train-card generators, `stickers.py`, the board-mat generator and the PDF scripts. The island needs its own generator, since towns and roads on corners and edges aren't 18xx tiles.

## Model

`model/economy.py` (first run) is **superseded**. Its harvester prices, copy counts and goods ladder were invented, so its "too expensive" result means only that those numbers don't fit each other.

`model/market.py` tests goods only. Harvesters are handed out on a timetable and have no price. 6 companies (4 players), 14 ORs, yellow OR 1-4, green 5-9, brown 10-14, 300 random islands, placeholder recipes, import $60. Bots build own villages mainly, with upgrades, so they leave brown sites half upgraded.

Rerun with the bonus per harvester and the proposed roster (the earlier table in this section is replaced). Average price of the five goods, price thresholds 3 / 12, import $60:

| Export rule | OR 1 | OR 4 | OR 7 | OR 10 | OR 14 | goods at $10 floor, OR 14 | stock left |
|---|---|---|---|---|---|---|---|
| none | 20 | 28 | 30 | 25 | 17 | 2.8 | 289 |
| fixed 0 / 2 / 5 per good | 20 | 28 | 33 | 31 | 28 | 1.4 | 149 |
| budget, small | 20 | 28 | 31 | 26 | 18 | 2.5 | 186 |
| budget, mid | 20 | 28 | 33 | 30 | 21 | 1.1 | 134 |
| budget, big (green $100 up to $25, brown $300 up to $35) | 20 | 28 | 34 | 33 | 32 | 0.0 | 104 |

Income per company, mid: $96 in OR 4, $196 in OR 9, $248 in OR 14 (all a company's harvesters, as scheduled).

Income from owning one harvester, per OR (average over companies that have started):

| | OR 3 | OR 5 | OR 7 | OR 9 | OR 12 | OR 14 |
|---|---|---|---|---|---|---|
| 1 | 24 | 41 | 50 | 49 | 60 | 56 |
| 1+1 | 49 | 71 | 82 | 79 | 84 | 77 |
| 2 | 24 | 62 | 81 | 78 | 94 | 100 |
| 2+1 | 49 | 93 | 114 | 109 | 120 | 121 |
| 2+2 | 49 | 117 | 140 | 132 | 141 | 139 |
| 3+1 | 49 | 93 | 120 | 127 | 139 | 139 |
| 2+3 | 49 | 136 | 163 | 150 | 157 | 152 |
| 3+2 | 49 | 117 | 146 | 149 | 161 | 157 |
| 3+3 | 49 | 136 | 169 | 170 | 179 | 173 |
| 4+2 | 49 | 117 | 146 | 149 | 169 | 168 |
| 4+4 | 49 | 136 | 175 | 185 | 202 | 195 |

- The mid export setting was judged against weaker production. It now leaves prices at about $21 and 134 goods at the end, so brown needs a budget between mid and big.
- In these pairs the side with more *extras* earns more until late: 3+3 beats 4+2 throughout, 2+3 beats 3+2 until about OR 9. Bots leave sites half upgraded and rarely fill four markers, which understates the side with more *sites*. Check the pairs again with human play.
- Bot choices, not player choices, throughout. No blocking, no rival roads, slots rarely bought.

### Cash model with new companies (`model/game.py`)

Companies float out of players' money (one shared pool, $2,400 for 4 players), pay for building, buy harvesters when the income gain over the ORs they expect to use it beats the price. Companies can't pay for a forced buy: the pool pays, else the company closes. 150 runs, 16 ORs, par $90 for the counts below, first 2+1 / first 3+1 / first 3+2 bought on average at OR:

| Copies | Full cap | Partial cap |
|---|---|---|
| 6/5/4/3/3/2 | 8.4 / 14.6 (44% of games) / rare | 10.1 / 15.6 (14%) / never |
| 5/4/3/2/2/2 | 6.7 / 13.5 (99%) / 14.9 (35%) | 8.4 / 13.8 (90%) / 14.9 (31%) |
| 5/4/2/2/2/2 | 6.7 / 11.6 / 15.0 (85%) | 8.4 / 12.1 / 14.6 (63%) |

- New companies are what move the game. With only the first three companies, the game never left yellow in any run, at either cap.
- Full cap is earlier than partial everywhere the two differ, by about 1.5 to 2 ORs for the first 2+1.
- Par $60 barely reaches green, so the bottom par stalls the game in this model.
- Fewer copies speed the game, but also close companies: about 2.5 of 8 at 5/4/3/2/2/2 under full cap, against 0.4 at 6/5/4/3/3/2.
- Lower bound on speed: the bots never buy a harvester just to rust a rival, share prices don't move, and one pool holds everyone's cash.

### Privates and 1s in the cash model (rough)

4 companies starting, par $90, full cap, 16 ORs, first 2+1 bought on average at OR:

| 1s in the deck | no privates | with privates |
|---|---|---|
| 5 | 5.5 | 5.8 |
| 6 | 6.0 | 6.7 |
| 7 | 6.2 | 7.2 |
| 8 | 6.4 | 7.9 |

- The bots can't show the pressure privates create. A $100 push bonus for the first 2+1 changed nothing, because bots don't buy out the earlier tiers to reach it. What slows green here is the supply of 1s and 2s, and player cash.
- Privates here cost players $400 out of $2,400, so at par $90 only three companies could float at first, which is part of the delay. At par $80, all four float and the first 2+1 comes at OR 6.9 with 7 ones.
- Companies closing rose to about 4 per game with privates, partly because bots pay twice face for them and drain their treasuries. Treat as a bot artifact, but watch treasuries in playtests.

### Green from the second rank

`model/game.py`, 20 ORs, 4 companies able to start, par $80, full cap, privates on, bots that value rusting rivals at 25 percent. First purchase on average at running OR (share of games):

| Copies of rank 1-6 | 2 / 1+1 (green) | 2+1 | 3+1 | 3+2 (brown) | green lasts | companies closed |
|---|---|---|---|---|---|---|
| 6/4/3/3/3/2 | 2.4 | 5.8 | 9.1 | 11.6 (83%) | 10.8 ORs | 2.8 |
| 6/5/3/2/3/2 | 2.4 | 6.4 | 9.4 (99%) | 10.6 (86%) | 9.7 | 4.2 |
| **6/4/3/2/3/2** | 2.4 | 5.8 | 9.1 | 10.3 (92%) | 8.7 | 3.9 |
| 5/4/3/3/3/2 | 2.0 | 5.6 | 8.9 (99%) | 10.9 (52%) | 13.6 | 2.8 |

- Green starts at OR 2 to 2.4 with privates and OR 4 without, in every version. The private-sale incentive (a made-up $100) is what moves it.
- "Green lasts" counts a game that never reaches brown as lasting to OR 21, so it overstates where the share is low.
- The 3+1 / 2+2 supply is the main control on green's length, as the designer suspected: 2 copies instead of 3 takes about 2 ORs off.
- 4+2 / 3+3 appears in 1 to 2 percent of games in 20 ORs, and 4+4 in none. The top two ranks are not being reached. Cause untested: price, the two-harvester limit, or bots' short horizon.
- Correction to the bonus discussion: "1"s now survive into green, until the first 2+1, so a 1 on a town makes 2 goods for $80 and the repeated-bonus case is live for a while.

### Why the top ranks were missing (designer's hypothesis: failures)

Same setup as above, 20 ORs, 6/4/3/2/3/2, first purchase at average running OR (share of games):

| Variant | 3+2 | 4+2 | 4+4 | closed per game |
|---|---|---|---|---|
| baseline | 10.3 (92%) | never | never | 3.9 |
| companies never close | 10.0 | 10.3 (100%) | 12.8 (100%) | 0 |
| closed companies may restart | 10.6 | 17.4 (95%) | 19.4 (62%) | 4.5 |
| bots don't know the game ends | same as baseline | never | never | 3.9 |

- Failures do explain it. With none, every game reaches the 4+4. The "never close" row is not a fair rule: shortfalls are free, about $4,900 per game paid by nobody.
- The survivors are broke. In the baseline, 4.1 companies are alive at OR 20 holding one harvester each (almost all 3+1 / 2+2 or 3+2 / 2+3) and averaging $21 in treasury. Bots pay nearly all revenue as dividends and pay twice face for privates, so this overstates how broke they'd be.
- Nobody in these runs buys above the harvester limit. `push.py` assumed a company at its limit may discard to buy, which standard 18xx does not allow. Its "two machines" rows don't apply: a company at the limit simply can't buy until rust frees a slot.

### Holding goods

`model/game.py`, same setup, 20 ORs, 6/4/3/2/3/2, closed companies restart. Earlier runs sold every good, so treasuries had to buy all building materials at 30 percent over, or import at $60.

| Company behavior | goods made | kept at harvest | dividends per game | sold into treasury | treasury at OR 20 | 3+2 first bought |
|---|---|---|---|---|---|---|
| sell everything | 234 | 0% | $7,960 | $0 | $19 | 10.6 (100%) |
| keep what the next two builds need | 243 | 17% | $6,891 | $445 | $21 | 11.3 (100%) |
| that, and wait out low prices | 244 | 19% | $6,824 | $558 | $23 | 11.4 (100%) |
| sell one, keep the rest (designer) | 292 | 72% | $2,966 | $4,280 | $202 | 14.1 (90%) |

- Keeping only what is needed for building changes little. The needed goods are often not the ones a company's sites produce.
- The designer's company makes about 25 percent more goods, builds about 50 percent more and has ten times the cash, but pays little to players. Fewer companies float (7.9 against 11.5 including restarts) and ranks come later.
- Failures hardly change, about 4 a game in every row (3.6 to 4.5), so dumping goods isn't what closes companies. The cause of failures is still open.
- Selling one good and later selling the rest into treasury is withholding under another name. With an "any payout avoids moving left" rule it costs nothing, so the share price rule decides whether it is a choice or the only strategy. See 3.2.
- Not modeled: manipulating prices against rivals, two companies under one president, cornering a good, or share price.

### Recipes and goods

Recipes (designer): road brick + lumber. Village lumber + bread + meat. Town lumber + brick + bread + meat. City 2 iron + 2 meat + bread.

One settlement taken all the way to a city, with two roads to reach it, needs: lumber 4, meat 4, brick 3, bread 3, iron 2. Scaled to 19 tiles that is 4.8 / 4.8 / 3.6 / 3.6 / 2.4, so the proposed 5 / 5 / 4 bread / 3 brick / 2 iron matches demand with brick and iron a little short, which is what the designer wanted.

`model/game.py` with the new recipes (bots keep what building needs, 4 companies can start, 20 ORs):

- **Iron is never used.** Bots built almost no cities (under one iron per game). Not evidence cities are bad, since bots have little cash, but iron has no domestic use until brown. Until then it is a good to hold or sell.
- **Lumber is the bottleneck good**, about 42 used per game against 26 brick and 19 or 20 of meat and bread. Tile counts changed prices little, because prices hit the top in every version.
- **Prices sit at $30 to $40 from about OR 4 on**, far above the arc `market.py` showed. That model handed out harvesters; here companies own one each and make about 12 goods an OR in total. Export budgets sized from `market.py` are too big for this pace. Thresholds of 2 / 6 rather than 3 / 12 help slightly.
- **More starting stock is worse.** With 6/8/6/6/4 in stock (thresholds 1/5) the first price falls, income falls, and green slips from OR 2.2 to OR 6.2.

### Iron in the village

Village is now iron + bread + meat (was lumber + bread + meat). One settlement to a city with two roads needs brick 3, lumber 3, meat 4, bread 3, iron 3, or 3.6 / 3.6 / 4.8 / 3.6 / 3.6 of 19 tiles. Putting iron in the town instead gives the same totals; only the timing differs.

Model (exports 15 / 20 / 25, thresholds 2 / 6, 120 games):

| | iron used | lumber used | lumber imported | iron at $35+ |
|---|---|---|---|---|
| no iron before brown | 0 | 43 | 10 | 26% |
| iron in the town, tiles 3/4/5/4/3 | 5 | 37 | 10 | 16% |
| **iron in the village, tiles 3/4/5/4/3** | 15 | 29 | 6 | 34% |
| iron in the village, tiles 3/5/5/4/2 | 15 | 28 | 4 | 52% |

(Tiles brick / lumber / meat / bread / iron.)

- Iron in the village also relieves lumber, the old bottleneck, and gives iron work from the first OR. Two iron tiles is too scarce: over half the ORs at $35 or more.
- "Leave 2 behind" on exports pushes late prices down to about $15 to $29 and isn't needed for iron now. Dropped from the proposal.

### Export ceilings (designer's balancing mechanism)

The earlier conclusion that prices pin at the top was caused by the trial brown ceiling of $35, which let exports run almost all the time. Same model, 20 ORs, average price of brick / lumber / meat / bread / iron:

| Exports (ceiling by phase) | OR 4 | OR 10 | OR 16 | OR 20 | ORs at $35 or more |
|---|---|---|---|---|---|
| old 15 / 25 / 35, thresholds 3 / 12 | 30 35 34 35 28 | 39 39 30 35 34 | 38 34 35 36 37 | 37 35 33 35 38 | 59 to 75% |
| none, thresholds 2 / 6 | 30 35 31 32 19 | 36 35 20 26 11 | 23 18 11 13 10 | 16 12 10 11 10 | 0 to 45% |
| 15 / 20 / 20, thresholds 2 / 6 | 30 35 31 32 22 | 36 35 20 26 25 | 27 19 18 19 26 | 22 17 17 19 24 | 16 to 46% |
| **15 / 20 / 25, thresholds 2 / 6** | 30 35 31 32 26 | 36 35 21 27 25 | 31 26 26 26 31 | 29 24 23 26 30 | 17 to 49% |

- Exports with a mid ceiling do hold prices in the middle, and turning them off collapses everything to $10. The mechanism works.
- Brick and lumber still spike to $35 around OR 4 to 10, when roads and villages outrun supply. That is the intended scarcity. The $45 to $60 ladder extension is withdrawn.
- Iron behaves as described: cheap iron is exported (about 25 per game), stock falls, price recovers. But in some games it overshoots: exports strip the last iron, nobody makes more, and the price climbs to $40 and stays there. A rule that exports leave 1 or 2 of each good behind would damp that. OPEN.
- Thresholds 2 / 6 leave a dead zone of 2 to 6 in which prices don't move. In the sample games iron sat at $20 for about 7 to 11 ORs.

### Harvest ceiling

Exact search, one company, two harvesters (the brown limit), four markers each touching three separate hexes. Goods made with all towns / all cities:

| Machines | X+Y total | Once per site | Every visit |
|---|---|---|---|
| two 4+2 | 12 | 16 / 20 | 20 / 28 |
| 3+2 and 4+2 | 11 | 15 / 19 | 18 / 25 |
| 4+2 and 4+4 | 14 | 16 / 20 | 20 / 28 |
| 3+3 and 4+5 | 15 | 16 / 20 | 19 / 26 |
| 4+3 and 4+5 (earlier proposal) | 16 | 16 / 20 | 20 / 28 |

A company with four markers reaches at most 12 hexes, so total capacity past 12 is wasted. The designer's two 4+2s fill it exactly. The earlier proposal for much higher extras overshot. Real sites share hexes, so expect less than the ceiling.

### Who gains by pushing

`model/push.py`: stylized networks, fixed goods price, exact best harvest, no cash limits. Change in income per OR from being the first to buy, against what a company has now:

| Purchase | Who gains | Who doesn't |
|---|---|---|
| first 2+1 ($250) | everyone, +28 to +84 | two 1+1s gain only +28 |
| first 3+1 / 2+2 ($330) | 2+1 holders, +90 to +180 | 2 / 1+1 holders gain nothing, but a rival's purchase costs them all their income and forces a buy |
| first 3+2 / 2+3 ($550) | one 3+1 (+210), one 2+1 (+90) | two 3+1s gain nothing, two 2+1s lose 60 (or 300 if a rival does it) |
| first 4+2 / 3+3 ($650) | one machine (+270) | two machines gain +54 to +81, 8 to 12 ORs to pay back |
| first 4+4 ($800) | one machine or none (+120 to +336), 3+2 and 3+1 (+72) | two permanents gain +24 |

With six companies and a limit of 2 there are 12 slots. The first 5 permanent machines leave some companies one machine short, which is what makes the 4+4 attractive to someone.

### Opening stock and the rise threshold

Starting every good at 5 with "rise below 2, fall above 6" is fragile: with 4 companies starting, stock is 1 after the homes and prices rise in OR 2; with 3, stock is 2 and they don't. Then green slips from about OR 2.4 to OR 6.2 (par $90). With "rise below 3" it doesn't: green comes at OR 2.3 (par $80) or 4.0 (par $90). Proposed thresholds: below 3 up, above 7 down.

### Starting corners

The 19-hex island has 12 corners touching 2 hexes, none adjacent to another, so all 12 can be homes at once. With 8 companies the last still has 5 to choose from. Each home also rules out one of the 24 three-hex corners next to it. The other 18 edge corners touch only one hex. Random deals: about 10 of the 12 touch two different goods, and 3 or 4 touch iron, so order of choice matters for iron.

## Components (PROPOSED)

Hex material is open: cardstock first and printed plastic later, or plastic now. See the options below.

Geometry: hex edge 38 mm, 65.8 mm flat to flat, 19-hex island about 329 x 304 mm before the sea frame. Adjacent legal settlements are 65.8 mm apart. Markers are 10 mm discs (18Dragon's `station-token.stl`). Three of them in a triangle need a base of about 24 mm, which leaves about 25 mm of edge for a road piece.

Pieces:
- Hexes: 19, plus spares for other counts and shapes.
- Sea frame, in six sections.
- Settlements, generic: village with 1 well, town with 2, city with 3. About 20 / 14 / 8. Upgrading swaps the piece and moves the markers.
- Roads, generic, about 60 (72 edges on the island).
- Markers: 4 per company, 32. Stock market markers: 8.
- Goods cubes, 8 mm, 5 colors, about 20 of each.
- Cards: harvesters, certificates, privates. Charters, market board, round tracker.

Companies (PROPOSED, made up, colony themed, name doesn't rely on color):

| Company | Color | Symbol |
|---|---|---|
| Tidewater Company | blue | wave |
| Cinder Cape Company | red | flame |
| Harvest Home Society | yellow | sheaf |
| Fernhollow Colony | green | fern |
| Amber Shoals Company | orange | fish |
| Stargazer Venture | purple | star |
| Ravensport Charter | black | raven |
| Lantern Point Company | white | lantern |

### The opening corner (designer)

`model/corner.py`. The first company to operate can buy out iron, bread and meat before anyone else builds a village. Four companies, 5 of each good, pay $26, import $60:

- It costs $312 for 12 goods beyond its own village. Every other company then pays $180 for its village instead of $78.
- It is nearly free of risk. An empty market raises prices every OR, so the hoard resells at a profit from OR 3 ($48), $108 at OR 4 and $168 at OR 5. Sold straight to the others in deals at $50, it makes $216 in OR 1.
- The cause is that any quantity can be bought at one price, while the only alternative costs more than twice as much.

`model/corner2.py` puts every candidate through the same attacks (opening, roads the next OR, one player with the first two companies, a late company). Extra cost to each other company in OR 1 / OR 2, and with one player running the first two:

| Rule | one company | two companies | hoard after OR 2 |
|---|---|---|---|
| today | 102 / 68 | 102 / 68 | 20 goods |
| limit 2 a good, 5 in stock | 0 / 45 | 51 / 68 | 9 |
| limit 2, 6 in stock | 0 / 23 | 0 / 68 | 12 |
| **buy only what you build with now** | 0 / 0 | 0 / 0 | 0 |
| build, plus 1 other good | 0 / 0 | 17 / 17 | 2 |
| market refilled to 1 or 2 after each turn | 0 / 14 | 0 / 14 | 25 to 30, at a profit |
| import at price + $10 | 30 / 34 | 30 / 34 | 20 |
| price climbs with each purchase | 61 / 41 | 51 / 34 | 20, at a loss |
| hold at most 6 goods | 45 / 0 | 102 / 17 | 6 |
| $5 a good held each OR | 102 / 68 | 102 / 68 | 20 |
| 8 in stock | 102 / 45 | 102 / 68 | 33 |
| free or flat-price home village | 0 / 68 | 0 / 68 | 23 |
| OR 1 in reverse order | 0 / 68 | 0 / 68 | 11 |

PROPOSED: goods are bought from the market (or imported) only as part of building, for that build. Selling, holding what was harvested, and deals between companies are unchanged. The earlier recommendation (limit 2, 6 in stock) is withdrawn: it fixes OR 1 but not OR 2. OPEN.

### Storage limit (designer: 3 / 5 / 7 in yellow / green / brown, checked at the end of the company's turn)

`model/corner3.py`, an attacker that tries every plan. Worst extra cost per rival in OR 1 / OR 2 for one company, then two companies of one player, and what the plan costs the attacker after resale (negative is profit):

| Rule | one company | two companies |
|---|---|---|
| today | 102 (-168) / 68 (-72) | 102 (-126) / 68 (-54) |
| storage 3, discards go to the market | 23 (-42) / 23 (-27) | 68 (-84) / 68 (-54) |
| storage 3, discards leave the game | 102 (192) / 68 (103) | 102 (-6) / 68 (-54) |
| storage 3 and at most 2 of a good bought | 0 (-42) / 0 (-18) | 51 (-84) / 34 (-36) |
| buy only for this build, with or without storage | 0 / 0 | 0 / 0 |

Where the discards go decides it: if they leave the game, a company can buy everything and throw it away. Storage is the only candidate that also limits a corner made by harvesting (a company keeping 3 of a good each OR has 6 / 12 / 18 after 2 / 4 / 6 ORs without it, 3 / 5 / 7 with it) and the sell-one-keep-the-rest way of withholding. PROPOSED: both, "buy only for this build" and storage 3 / 5 / 7 with discards to the market. OPEN.

### Audit against ideas.md (2026-11-30)

Changed by the designer, so not drift: one build action instead of a road and a settlement; slots instead of owned towns; three levels; whole-machine harvest; exports and prices at the end of the OR; no ports; full cap; no auction of a failed company's assets; the president pays; 1889's pars; goods and recipes; green starting at the 2 / 1+1.

Drift, introduced without the designer deciding. All answered on 2026-11-30:

| | ideas.md | now | introduced when |
|---|---|---|---|
| a | phase 3 is 2+1 / **3** | **DECIDED:** 2+1 only | |
| b | phase 5 is **4+1** / 3+2 | **DECIDED:** 3+2 / 2+3 | |
| c | ends at 4+2 | **DECIDED:** ends at 4+4 (phase 8), which rusts the 4s | |
| d | perhaps bankrupt a company that neither produces nor builds | **DECIDED:** in | |
| e | perhaps bribe the robber in stock rounds | **DECIDED:** kept for later | |
| f | a hex already produced can't produce again "when multiple harvesters run" | **DECIDED:** once per settlement per company per OR | |
| g | not stated | **DECIDED:** settlements may not be on adjacent corners | |
| h | a bonus good matches 1 produced | **DECIDED:** the same or different, both produced there | |
| i | not stated | **DECIDED:** all building needs a road connection, except the home | |
| j | the dividend is sold from the produced goods | **DECIDED:** only goods harvested this turn, to the market or to another company at any price | |

### Starting prices and yellow exports (designer's questions)

`model/game.py`, brought up to date (exports and prices at the end of the OR, storage, current recipes and tiles). 120 games a line.

- **Yellow never exports**, as the designer noticed: 0.0 goods a game at $20 with a $15 ceiling. Prices only rise in yellow, so nothing ever comes down to $15.
- Starting prices matter for about the first five ORs. By OR 8 every version is at the same prices, because production and building set them.
- By rarity (iron and brick $25, lumber and bread $20, meat $15) the opening village costs $79 instead of $78, the road $59 instead of $52, and green comes slightly sooner (OR 2.1 against 2.3).
- All at $15 delays green to OR 3.4. Prices by rarity don't.
- A yellow ceiling of $20 exports 2.7 goods a game by rarity (5.3 with everything at $20), for about one more import. It's a small change either way: yellow lasts one or two ORs of exports.

**DECIDED:** iron and brick $25, lumber and bread $20, meat $15, and a yellow ceiling of $20 with the $20 budget.

### Hoarding village goods in OR 1 (designer)

`model/hoard.py`. With 5 of each and storage 3, two companies can make the last of four import its whole village ($180 instead of $79). One can cost it $40. The set fills all three storage places, and a second village needs two roads first (designer), so the hoarder must buy its road goods fresh each turn: keeping a set is a move against the last company, not ordinary prudence, as this first claimed. It costs the victim about one sixth of its treasury, and the answer is to operate earlier by parring higher. The dial is the opening stock: the number of hoarders needed against the last of four companies is the stock less 3 (5: two, 6: three, 7: not possible). Kept at 5, to watch.

### Rushing the first harvesters (designer's question)

`model/rush.py`. A home touches at most 2 hexes and each hex is worked once a company per OR, so **two 1s are the most a home can use**; a third 1 makes nothing until the second village (about OR 4). Harvesters are bought after the harvest, so one bought in OR 1 first works in OR 2.

- A second 1 costs $80 and makes one good an OR (about $25), usually for three ORs before the 2+1 (OR 4.8 in the model). By OR 6, a lone company that buys 2 in OR 1 has harvested about $30 more than if it had bought 1 (407 against 377). Not a dominating move by itself.
- If **all four** buy 2, green starts after OR 1 (six 1s, then two 2s), and goods harvested in OR 2 go from 4.1 to 10.7. That's the real effect: the table together, not one company.
- No single company can bring the 2+1 in OR 1 if the others buy 2 or fewer. Four companies can if the others buy 3 each. Pushing needs help, partly because the limit of 4 is checked before rusting (playtest item 4). Changing that item would weaken the protection.
- 40% of maps have no 2-hex coast corner that gives brick and lumber.

### The rules engine's first findings

`engine/`, 80 games of four simple bots each way. The bots make no deals of their own and invest poorly, so lengths and scores mean little; read the differences.

- **Superseded (see below):** building, harvesting or buying a harvester prevents bankruptcy. Before this, a rusted-out company could pay for a harvester and go bankrupt anyway. With no harvester it can't harvest, and if it can't pay for a build either, its president is forced to buy a harvester in step 5 and the company fails as idle in step 7. All 3.4 idle failures a game were companies that began the turn without a harvester (who paid for the new one, and why they could not build, was looked at only in examples). If a company that starts its turn without a harvester can't be idle, there are none (the switch was replaced by the rule).
- **DECIDED, not said in the draft before:** a company sold in a stock round can't be bought back by the seller in it. With four markers placed, no villages, only roads or upgrades. No trading after the build, except selling the harvest. Discards over a new limit are immediate. A player over the certificate limit must sell on their stock round turn.
- **Mod bug, fixed:** nothing in the Lua ever set BROKE, so the game didn't end by itself when the bank broke.
- 3.7 companies start in OR 1. With 7 of each village good and everyone hoarding, 0.7 of them import; with 5 of each, 1.7.
- Six 1s are gone in OR 1 in every version; eight 1s move phase 2 from OR 1.5 to OR 4.0.

- **DECIDED: there is no idle bankruptcy.** Companies fail only by not buying a harvester they must have, or by entering B. The rule went because with "build, harvest or buy", idleness is only by choice (designer's suspicion, checked). In 24,927 turns begun with a harvester and a marker (120 games), the company could always harvest, and one without a harvester must buy one or fail in step 5. Left over: a president who chooses not to. Bankruptcy by failing to buy (26 in 60 games of simple bots) or by entering B (3) still happens. The alternative, build or harvest, checked before buying: 192 idle failures in the same 60 games, and presidents pay for a harvester 162 times instead of 335.

### The first Haiku game

Haiku at low effort against three simple bots, 46 ORs, 118 decision calls, 104 legal at the first try. It came last.

- A token dividend holds the share price: Cinder Cape paid about $20 a turn for 46 ORs, and 237 of all 287 company turns paid something without moving the price. **DECIDED (designer): paying $20 to stand still is fine.**
- It built on a one-hex corner with ten 2-hex corners free, and never grew. **DECIDED (designer):** not a rule but missing input. Players are now shown the hexes, worth and rarity of each home site and where it can grow. Simple bots choosing homes that way beat the same bots choosing at random by about $765 a seat, one-hex homes by $647, and their old choice by $217 (standard errors about 100, 120 games each, old and new seats in the same games).
- Phase 4 came at OR 41. Watch the stall, but with better players.
- Nobody made a deal.

### The first Opus game: early observations

Four Opus seats (`engine/matches/opus1`, not in git), as far as OR 4.

- Three companies upgraded their home to a town before building a second village. From green, a new company can then take the open slot as its home for $60, against $139 for a village at that moment, and a town gives twice the goods of a village (two 1s: 4 against 2). Two companies did it in OR 4, one of them the sibling of the company that built the town. The fee goes to the bank.
- **DECIDED (designer): leave the slots alone.** Not clear whether it is bad. The board is far more open than expected. But two companies of one president building together and leeching off each other's upgrades is wanted: owning two companies that help each other is very powerful in 1830.
- Siblings also sell each other goods and harvesters for $1 (both allowed).
- Phase 4 began in OR 4: a new company with $900 bought two 2+1s and a 2+2 in its first turn. The model had phase 4 near OR 8. WATCH: the pace.

### Three overnight Opus games (low effort, islands 11, 12, 13, the new rules)

opus2 to OR 28 (bank broken), opus3 to OR 26, opus4 to OR 25; stopped by a cost cap. Not in git.

- A second village before a town in OR 3 by 3, 4 and 3 of the first four companies (one in the first game). Green starts in OR 5, 3, 3 and brown in OR 6, 5, 4. Settlements 7, 8, 6 after OR 3, but only 10 to 12 ever: almost nothing is built after OR 10.
- Phases 2 to 5 take one to three ORs, after the private buy-ins float three or four companies. All eight float, which is more than in 1830 (designer: usually six in green there). WATCH.
- Goods fall to $10 to $15 from about OR 13, with 80 to 155 in stock.
- One harvester passed between two siblings for $1 each OR, for ten ORs (opus4). **DECIDED (designer): leave it. It happens in 1830 and is a losing strategy there; here bankruptcy may make it less so. Bankruptcy may be the problem; more data first.** No "once an OR" rule, and no rule about restarted companies: they are hard to remember and don't feel right.
- A failed company restarted at $100 and its treasury passed to siblings' dividends, twice (opus4, RC). Left alone for the same reason.
- The first 4+4 came in OR 13, 16 and 21: the 1871 ending would fall after OR 16, 20 and 26.

## Decision log

- **1.1** President pays when a company can't afford a required harvester.
- **1.2** Partial capitalization, as the starting point for testing.
- **1.3 / 1.4** Roads are shared. Towns act like station tokens but don't block. Cities block rivals' routes.
- **Input:** not all 8 companies start at once, and a company needs roads between towns. Finding A corrected, finding E added.
- **0.3** 3 to 5 players.
- **1.3** Settlements are generic too. Companies own markers only.
- **1.8 / 1.9** One build action per OR. Upgrading gives a free marker, placing in an existing open slot costs money.
- **2.7** Village (1 slot), town (2, green), city (3, brown).
- **3.5** From green, a new company may start in an open slot or by upgrading a site.
- **1.1 / 3.6** If the president can't cover the purchase, the company goes bankrupt and its markers are removed. No auction.
- **Reopened:** blocking (1.4), because the old rule assumed owned towns. Earlier log entries on 1.4 are superseded.
- **Island size:** 19 hexes is now plausible. Keep testing it, with its own shape.
- **Correction:** Y on a harvester is additional. Findings B, C and D and the output table rewritten.
- **1.1** President must sell all sellable shares, keeps the cash if still short.
- **1.4** Full villages, towns and cities all block.
- **1.8 / 1.9** Buying a slot is a build action, paid with money. One marker per company per site.
- **1.10** Marker limit 4, tentative.
- **2.2** Yellow export is small.
- **3.5** Home costs the normal price.
- **3.4** Whole-machine reading, with higher + on later machines.
- **1.1** Failing company's own shares excluded from the forced sale.
- **1.9** Slot price by site level: $40 / $60 / $100 to start.
- **1.4** Yellow blocking stays.
- **2.2** Exports are demand with a price ceiling, per phase, not fixed.
- **2.4** Spread about 30 percent, not $5.
- **2.5** Speculative holding is intended play. Storage limit reopened.
- **3.9** Harvester limit 4 / 3 / 2, drops partway through green and in brown.
- **2.2 / 2.4** Dollar-budget exports; round sell prices; import $60.
- **3.4** A harvester's goods are X+Y plus 1 per town and 2 per city it visits.
- **3.10** Bonus is per harvester, not per site.
- **3.8** Draft prices rejected for stalling at 3+1 / 2+2 (designer). Revised proposal pending.
- **3.8** Prices $80 / 150 / 250 / 330 / 550 / 650 / 800 as the test set.
- **3.11** 3+1 / 2+2 rusts at the first 4+4. No harvester export.
- **1.2** Capitalization reopened, leaning full.
- **1.2** Full cap, 60% float, lowest par $60.
- **3.12** More 1s, so four starting companies each get two with one short.
- **4.2** Privates are in, 1830 style, to press toward green.
- **3.12** Fewer 1s preferred over 7. **3.13** added: ORs per set was an undeclared model assumption.
- **3.12** Green starts at the 2 / 1+1. One yellow rank, three green, three brown. 6 ones.
- **3.12** Copies 6 / 4 / 3 / 2 / 3 / 2 / unlimited.
- **Finding:** company failures are why the top ranks don't appear in the model.
- **3.6** Closed companies may restart. **Harvester limit:** no buying at the limit, as standard.
- **3.2** Share price rule rewritten (proposed). Earlier "half the share price" withdrawn.
- **3.2** Share price rule decided, with a double move at twice the share price.
- **Rules draft:** `rules-draft.md` 0.1 written. [OPEN] marks undecided items, [CHECK] marks gaps filled without approval.
- **2.1** Goods named. Recipes set by designer. Tile counts 5 lumber, 5 meat, 4 bread, 3 brick, 2 iron proposed.
- **2.2** Export ceilings moved to mid-ladder after the designer pointed out that they should stop at a threshold. Ladder extension withdrawn.
- **2.1** Village takes iron, bread, meat.
- **2.1** Village confirmed as iron + bread + meat. Opening stock 5 of each good.
- **2.6** Dividends as in 1830: IPO shares pay nothing, pool shares pay the company.
- **Thresholds** proposed as below 3 up, above 7 down, because 5 opening stock is fragile at below 2.
- **3.1** 1889's stock market. Starting cash $2,400 total.
- **3.5** No ports. Homes on any legal edge corner.
- **Island:** standard hexagon of 19, with other shapes as variants.
- **4.2** Private effects set by designer. My earlier effects list withdrawn.
- **4.2** Effects need company ownership, so start in green, and use the build action. Privates 5 and 6 are fixed to companies.
- **3.1** $60 par added, bankruptcy zone on the left, yellow zone kept, bank $12,000, certificate limit as 1830.
- **0.1** Name: 18Colonizers. **0.3 / 3.3** All 8 companies at every count.
- **1.7** Bank breaks, set finishes. **3.13** 1 / 2 / 3 ORs.
- **New:** companies may trade or sell goods and harvesters with each other if both presidents agree. Harvesters at any price, as 1830. Details in `rules-draft.md`.
- **9** During a forced purchase, goods may be sold only to the market.
- **Phases** are numbered by the harvester's X+Y total: 1, 2, 3, 4, 5, 6, 8 (no 7). Colors: 1 yellow, 2 to 4 green, 5 to 8 brown.
- **Rusting:** 3s rust at phase 6 (was 5), as in 1830. Limits and rusting belong to the phase, so they're on the phase chart rather than the cards.
- **2.2 / 2.3** Exports and price changes happen at the end of each OR, not the start, so the opening stock isn't exported. **Float-ups:** sold-out companies move up at the end of a stock round.
- **TTS panels:** operating panel (trade, build, harvest, dividend, operating order) and transfer panel (goods, cash, harvesters between companies, both presidents confirm). Dividends count the certificates in each player's area. Deals follow the draft's rules: at least $1 unless things change hands both ways, and harvester limits apply.
- **TTS stock round:** by dragging certificates, as in 18Dragon: par, buy, sell and dump each ask first. Money is a ledger in the script with transfers only, and the bank is the remainder. Charters are locked and teleported. New Game restores every piece. PROPOSED and built: a sale drops the price one space for each share (1830); the 60% holding limit and the certificate limit warn but don't refuse. Turn order, passing and the auction are by hand.
- **TTS auction:** 1830's waterfall auction, run by a panel after New Game, checked against the 18xx engine. Priority afterwards goes by the last outright purchase. Private 5 brings 10% of Tidewater, private 6 Cinder Cape's president's certificate with a par chosen at once. Privates pay by where their card lies, until phase 5. Repository made public; art on gh-pages.
- **TTS harvesters:** dragged to a charter; phases, rusting, limits, discards, forced purchases (goods, then the president's cash, then other companies' shares, then failure) and restarting failed companies. Privates are dragged to a company from phase 2, for half to twice face, and their effects are buttons. PROPOSED and built: discards leave the game; the harvester limit is checked before rusting, as in 1830; shares may only be traded in operating rounds by a president forced to.
- **2.5** Storage limit 3 / 5 / 7, excess back to the stock. Buying stays unrestricted; "buy only for this build" is rejected by the designer: it would remove market manipulation, which the game wants.
- **Stock:** one space down per share sold, after the whole block is paid at the old price. **Harvesters** are bought only on a company's own turn, from the bank or another company, after its dividend. A company must own one even with no marker on the board: there is no way to force a company out of owning none.
- **Stock:** nothing is sold in the first stock round.
- **Stock:** a turn is sell, then buy. Not 1830's sell-buy-sell.
- **Home:** required as a new company's first build, before it may harvest or pay. **Dividend sales** to other companies at any price: built. OPEN: whether a company without a home may be dealt with, and whether the price of a good sold for the dividend is capped. Stripping a new company before its first turn returns its president all of their money at once (`model/strip.py`, 60% of both companies: 480 in, 480 back, and two spaces on the other company), and it survives if the goods it was sold make a village.
- **Home:** a company without a marker on the board can't be approached by others. On its own turn it may deal, if it can still pay for its home afterwards. The price of a good sold for the dividend isn't capped.
- **3.4** Roster confirmed as built, including 2+1 alone, 3+2 / 2+3 and the 4+4.
- **2.2 / 2.4** Starting prices by rarity (iron, brick 25; lumber, bread 20; meat 15). Yellow exports up to $20. Opening stock: see the OR 1 hoard below.
- **DECIDED, the OR 1 hoard: 7 each of iron, bread and meat, 5 each of brick and lumber** (to be tried). three ideas from the designer, in `model/hoard2.py` and `model/game.py`. Extra paid by the last of four companies if 1 / 2 / 3 others hoard: now $40 / 101 / 101; 7 of each village good $0 / 40 / 74, with no change of pace; 8 different village recipes with 5 of each, average $34 / 62 / 76; 10 of each good $0 / 0 / 40. With 10 of each, a yellow export of $20 delays green to OR 3.5 and $60 to $25 to OR 2.4; **$100 to $25 keeps it at OR 2.1**, with prices in OR 2 to 6 close to now.
- **First-turn deals** keep back only the price of the home. The president paying for the harvester, selling shares, or being stuck without any to sell is accepted.
- **Pay or withhold:** what a company sells of its harvest is paid in full or withheld in full (designer). Withheld money goes to the treasury and the share price moves left, as for paying nothing. Unsold goods still stay, up to the storage limit. (`model/game.py` already withholds everything when that gets a company to its next harvester.)
- **Round payouts:** the company pays in whole $10s and keeps the rest ($157: pays $150, keeps $7). The share price moves by the $150.
- **After the first Opus game (designer):** one build lays one or two roads for one brick and one lumber; the Roads private's two free roads don't use the build; 6 towns and 3 cities in all; the 30, 20 and 10 spaces are yellow; the least par is $65; ten 1s at $40. The pace (phase 5 at OR 4) is fine. CONSIDER: instead of the bank breaking, the end is triggered by the first 4+4: one more stock round, then a set, and the game is over (as in 1871). Bank break left as it is for now.
- **The end (designer):** the game ends when all 6 towns and 3 cities are on the island at once: the set in progress is finished, then one stock round and one full set of 3. Full colonization is the goal, rather than the last harvester (1871) or the bank. The bank break stays as a backstop. In the overnight games it would have come after OR 19, 23 and 14. It can always be reached: an upgrade needs no marker, and failed companies leave their settlements.
- **Brown exports $250 a good up to $25** (was $150): 25 / 16 / 12 / 10 at $10 / 15 / 20 / 25. The overnight games made about 73 goods a round late (9 a company), nearly all for the market, and 45 to 66% of late prices sat at $10. Played again with the same goods, $250 gives an average of $18 to 19, 19 to 27% at the floor, and a price that moves 70 to 84% of the time. The $10 floor and the $12,000 bank stay (designer): poker chip sets hold $12,000 to $15,000, so a game that needs more is too much.
- **Goods prices move two steps at the extremes:** none left, up two; 15 or more, down two (designer: big swings make sense). The goal: an interesting choice of what to harvest, driven by the market. A good that is short is left to rise while others are made, then made in quantity when it pays, then glutted and waited out. On the real late maps a company can shift 44% of its harvest between goods, and 70% in the middle game. With this rule one good's price ranges over $15 and jumps by $10 or more 44% of the time, against $10 and never. Looking one round ahead didn't pay a single company in a simple test: one is an eighth of the market.
- **Queue (designer, not decided):** (1) a completely different idea for the privates, more fitting a game of settling an island than 1830; the designer has it, details to come. (2) Market ceilings by what a company has built: two more rows on top; entering $110+ needs a town, $140+ a city and a town (two cities count), $200+ a city and two towns, $350+ two cities, a town or better and a village or better. Separate from each other.
- **Price caps and two more rows** (designer). The market's right-hand column is $350, $390, $450. To enter $110+ a company needs a town, $140+ a city and a town, $200+ a city and two towns, $350+ two cities, a town and one more settlement; any marker counts, and a city counts as a town. Each step is checked, up as well as right; a step not allowed isn't taken and the rest is lost. Why: late money had nowhere to go (the certificate limit is full, and reinvesting paid worse than extracting), and in opus5 (stopped at OR 17) one player paid dividends from sister companies' treasuries, about 59% of three companies' payouts from OR 9 to 14. In opus5 all 11 crossings of $140 and all 4 of $200 would have been held; in opus2 to 4, 9 of 30 and 17 of 24. The players are told only that the caps should influence what they pay out, to see what they make of it. Held back so that this is tested alone: a cap on the price of harvest goods sold to a sister, and the president paying for builds.
- **Eight 1s, not ten** (designer, after opus7, stopped at OR 10): with the 2/1+1s yellow, yellow ran six one-OR sets and only four companies floated. From SR 8 on, players had $300 to $550 in cash and $800 to $1,100 in shares, but kept cash back "for a forced harvester" and nobody started a company, which favored the leader. The instructions now say that shares in other companies already cover a forced purchase, and that a stall favors whoever is ahead.
- **Advice after opus8** (designer; stopped at OR 5): with Population Explosion named as the example of a valuable private, 15 auction answers passed to save for it, and the first five privates went at or below price ($15 to $40 against $35 to $80 in opus6) while it went for $130. All four then parred at $90 to $100 for "the biggest treasury", hoping others would help, and only one company floated in OR 1, though each could have floated alone at $70. The instructions now name no private, say early companies par low and later ones high, say to plan to float alone, and offer the attack of buying and selling a rival's shares.
- **Seven green harvesters, and cheaper ones** (designer, during opus9): four 2+1s and three 3+1/2+2s instead of three and two, so that with all eight companies out the table must go to brown, but green lasts a little longer. Prices: 2/1+1 $100 (was $150), 2+1 $180 ($250), 3+1/2+2 $300 ($330), 3+2/2+3 $500 ($550), 4+2/3+3 $600 ($650); 1s $40 and 4+4 $800 unchanged.
- **Slot fees: $40 village, $100 town, $200 city, paid to the companies already there, split equally** (to the bank if none) (designer). A town costs its builder about $250 to $390 and a city $430 to $670 in goods; a slot was a fifth to a quarter of that, paid to the bank. Now the builder is paid for the company it lets in, a slot that lifts a price cap costs something, and paying a rival or a sibling is a choice. In the mod the panel asks whose settlement it is.
- **Advice after opus10** (stopped at SR 7): players with $330 to $370 passed for want of $20 to $60, and wouldn't sell to close the gap because selling "lowers prices" and costs the sold-out rise. The instructions now say a company parred a little short can float later, that a rival's shares sold together cost the seller nothing and hurt the rival, and that when every share is held money can only go into new companies. Also: an ability's value depends on when it is used.
- **Cheaper harvesters** (designer, during opus11): 2/1+1 $80, 2+1 $120, 3+1/2+2 $200, 3+2/2+3 $350, 4+2/3+3 $500; the 1 ($40) and 4+4 ($800) unchanged. In opus11 every company ran a single harvester: the seven greens went one to a company, a second would nearly have doubled each harvest and paid back in two rounds, but treasuries are paid out and a second meant a withhold. Brown then sat still: nothing rusts until a 4+2 is bought. Cheap greens make doubling up a real choice, and every company with two leaves another with none; the 3+2 at $350 is the obvious second harvester in brown, Six greens, not seven: two 3+1/2+2s (designer: split the difference). With two 3+1/2+2s, three 3+2s and two 4+2s, at most seven harvesters survive the first 4+2, so with eight companies running someone must buy a 4+4.
- **$140 needs two towns** (designer; a city counts as one), not a city and a town. In opus11's final position only RC changed (two towns, no city: $140 to $200), freeing a company with no city in reach, while companies with a city and no second town stay held. Resource imbalance is by design (designer): where a company builds is meant to matter.
- **Advice from the opus11 critiques:** standing still at a cap (three of four players lost to it), the town and city supply as a race, unused capacity, being blocked by your own company's full settlement, growth rates before ending the game, and goods that are scarce early may flood later.
- **Ten companies** (designer): Mistral Bay Company (MB) and Copperhill Guild (CH) added, names as placeholders. Certificate limit 25 / 19 / 15 (was 20 / 16 / 13; designer: +3 at four players, so about 75 of the 90 share certificates can be held at every count). 98 certificates for a limit of 64 at four players, so late stock rounds have something to buy, and more companies compete for the 21 town and city slots.
- **After opus12 and opus13** (island 44346; opus13 with seat 1 told to be aggressive): brown moved at last (phases 5 to 8 in OR 9 and 10, four forced purchases), but both games ran to the bank (OR 21 and 22), the island one town short for five rounds in opus12. Of ten companies only eight started: late companies saw no town or city left to build and the caps held them at par, though open city slots stood available as homes in both games while players could raise the money. The view now lists open town and city slots as homes when a company could be started, and for each place a company can reach, what it adds to that company's own harvest and cap (HH in opus12 was shown "$35 of goods a turn" for a town slot that would have added three or four goods and lifted its cap). Advice: places are limited; holding back part of a harvest; IPO shares below market.
- **Back to eight companies** (designer, after opus12 to 15: the ninth started once in four games, the tenth never), and the certificate limit back to 20 / 16 / 13. The table layout for ten stays: it holds eight as well. Four games in a row have run to the bank, at OR 21 or 22.
- **The robber (now called the bandit), an optional variant** (designer): bribes in the stock round, the highest paid at its end, and the robbed hex produces nothing. Something to do with late cash, and something interactive. Off unless a game turns it on.
- **The robber in the mod** (designer, after opus16: "the leader getting hit is the ideal"). A pawn, switched on at the New Game plate (off by default), beside the island when on, on the shelf when off. A bribe panel on the player's stock round turn from SR 2; at the round's end the highest bribe is spent and the rest come back; the winner moves the piece by hand. The operating panel names the robbed hex; harvesting stays by hand. In opus16 (island 836) every bribe and placement was reasoned (insurance priced against a loss, reading rivals' bids, always at the leader), $295 went to the bank in 6 wins, about 20 goods were lost, the top two finished $11 apart, and the game ended by colonization in OR 17.
- **After opus16's critiques:** the robber read as minor to all four players ("a small tax"); now, wherever it ends, its winner removes one good of their choice from a company with a marker touching that hex, if any holds goods (designer, as in Catan). The cap wording was misread (a city plus two towns read as "a city and a town"), so every cap is now written as towns or cities counted once each. Advice: a reserve needs a date; a harvester can cap a company harder than its settlements; starting a phase unlocks rivals' abilities; a private held at the end is worth nothing; removing goods from the stock turns a glut into a shortage (no player used Unexpected Demand that way, which was its point).
- **Release candidate 1 (2026-12-02):** the designer calls the rules as they stand the release candidate, to be changed only by what human playtests show. Last change before it: the bandit's stolen good goes to a started company of the winner's choice (their own, or anyone's but the one robbed), after opus21 (island 57670, seat 1 told to attack with the bandit: it won all 7 bribes for $284, took 3 goods, and came first, where in opus20 with goods removed it came last). The old form stays in the engine as `robber_gives: False`. Tagged `rules-rc1`.
- **Release candidate 2 (2026-12-02):** a bribe for the bandit is an action, so it counts for priority ("priority goes to the player after the last to buy, sell or bribe"); before, bribes didn't affect priority. The AI players are told the two reasons to bid (to take a rival's key good, to protect their own) and both costs. Tagged `rules-rc2`.
- **Release candidate 3 (2026-12-02):** the private texts from the wording pass (two templates: "Close during the turn / build phase of a company you control"); privates count toward the certificate limit until closed, in every phase, so holding one has a cost; ties in operating order: further right, then top of the stack, with arriving tokens going under; "you control the companies you are president of"; "Settlers may build the home" dropped (the home is only the first build). Tagged `rules-rc3`.
- **After the opus17 and opus18 critiques** (island 98427, with and without the bandit; both ended by colonization at OR 16, 8.3): the designer keeps the bandit as it is ("not meant to be THE thing to win the game, just something to add a bit more interactivity") and the late forced 4+4 as intended. Advice added: the harvester limit can trap a company full of harvesters that will rust; count the cheap permanent harvesters left; a president's cash helps only a company with no harvester; floating a rival's second company works for their presidency.
- **Auction advice:** a private two players are bidding on won't go cheaply; look at what nobody is contesting.
- **New privates, on the branch `new-privates`** (designer; engine only, the mod is unchanged; tag `before-new-privates` is the state before). Seven privates at three times their income ($5 to $30, two at $10), closed for an ability by the player who owns them: Windfall, Importer (green), Unexpected Demand (green on), Highway Team, Settlers, Migration (green), Population Explosion (brown). No buy-ins, no share or presidency. They stop paying at phase 5 but can still be used. Auctioned 1880's way, one at a time, the first bid going round the table. Choices made in building it: from phase 5 they don't count to the certificate limit; after the last private, whoever would open the next has priority; on another player's turn an ability is used by that president asking the owner. Abilities were worth 2.1 to 2.6 times the price at early prices (Importer 3.7).
