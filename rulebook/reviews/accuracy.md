# Accuracy review of rulebook/rulebook.md

Sources checked: rules-draft.md (the authority), engine/game.py and engine/board.py, data/*.json, and the printed
components in design/*.dc.html (renderVals data and the static text). Items already listed in
rulebook/open-questions.md are not re-reported unless the rulebook misstates them.

Every number in the rulebook was checked against the data files: prices, harvester copies and rust phases, limits,
storage, ORs per set, par values, starting cash, certificate limits, the bank, market rungs, starting prices and stock,
the export table (all 15 cells recomputed), the price-change bands, slot fees, recipes, piece counts, the stock market
rows, the B rows and the price-cap key. All of them are correct. The worked examples were recomputed: the auction,
float, change-of-president, dividend, operating-order, end-of-OR and first harvest examples are correct. The second
harvest example is wrong (W1).

---

## 1. WRONG

### W1. Harvest worked example (after 11.3.4): wrong total. Most serious finding.
- **Rulebook (line 956):** "FH has a city at corner A, touching Lumber, Bread and Iron, and a town at corner B,
  touching Meat, Meat and Brick. ... Its 2+2 visits A and takes Iron, and visits B and takes Meat. Its 2 extra goods are
  Lumber at A and the second Meat at B. The city's bonus is 2 Iron; the town's bonus is 1 Meat. FH harvests 1 Lumber,
  4 Meat and 3 Iron: 8 goods."
- **Source:** rules-draft.md:146: "each town visited gives 1 extra good ... each city gives 2". Count it: Meat = 1
  (visit at B) + 1 (extra at B) + 1 (town bonus) = 3. Iron = 1 (visit) + 2 (city bonus) = 3. Lumber = 1. Total
  2 visits + 2 extras + 3 bonus = **7**. The 8 in the first example (rules-draft.md:147) comes from 2 *cities*; this
  example has a city and a town. engine/board.py:203-209 gives the same total: one good per hex taken plus one bonus
  good per level.
- The figure brief at line 960 repeats it: "Below, the total: 8 goods."
- **Correct text:** "... The city's bonus is 2 Iron; the town's bonus is 1 Meat. FH harvests 1 Lumber, 3 Meat and 3
  Iron: 7 goods." Change the figure brief to "the total: 7 goods". If 8 is wanted alongside the 2+2 example, make B a
  city and give it a second bonus Meat: then 1 Lumber, 4 Meat, 3 Iron = 8.

### W2. 7.3.1: the "$0" row is worded so that withholding seems to matter only at $0
- **Rulebook:** "| Pays or withholds $0 | left 1 |"
- **Source:** rules-draft.md:111-115: "Withheld proceeds all go to the treasury, and the total paid out is $0 ... $0 |
  left once". design/StockMarketSheet.dc.html (price moves panel): "Pays $0 or withholds | left 1".
  engine/game.py:1083, 129: a withhold gives paid = 0, and that is a step of -1.
- The row reads naturally as "(pays or withholds) $0". A player who withholds $150 could then conclude the token does
  not move. The board prints a different, correct phrase.
- **Correct text:** "| Pays $0, or withholds | left 1 |", matching the stock market board.

### W3. 9.1.2: "may not trade with the market" after the build, but the rules later sell to the market
- **Rulebook:** "After the build, the company may not trade with the market or make deals, except to sell harvested
  goods in step 4."
- **Source:** rules-draft.md:171 (forced purchase): "Sell all goods the company holds, to the market only". This
  happens in step 6. rules-draft.md:122: storage excess goes "to the market for nothing" in step 7.
  engine/game.py:1143-1148 and 1232-1239 do both.
- As an absolute rule, 9.1.2 contradicts 13.2.3 step 1. A careful player could also read it as forbidding the step 7
  return.
- **Correct text:** "After the build, the company may not trade with the market or make deals. The exceptions are the
  sale of harvested goods in step 4 (section 12.1), the forced sale of goods in a forced purchase (rule 13.2.3) and the
  return of goods over the storage limit (rule 13.3.2)."

### W4. 9.3.9: "Goods change hands after step 1 only as sales in step 4"
- **Rulebook:** "Harvesters change hands between companies only in step 6 (rule 13.1.6). Goods change hands after
  step 1 only as sales in step 4 (rule 12.1.3)."
- **Source:**
  - rules-draft.md:215: the bandit winner "takes one good ... from one of those companies and gives it to any started
    company". This moves goods between companies at the end of an SR.
  - rules-draft.md:197: Windfall and Importer "can be used at any point of the turn", which includes giving goods to
    another company.
  - rules-draft.md:171-172 and 122: goods go to the market in steps 6 and 7.
  - engine/game.py:616-620 (bandit) and 1004-1019 (Windfall and Importer).
- **Correct text:** "Between companies, goods change hands after step 1 only as sales in step 4 (rule 12.1.3), by
  Windfall or Importer (rule 5.4.3), or by the bandit (rule 15.1.10)."

### W5. 4.4.2: harvesters are placed "above the charter", but the printed charter has a Harvesters space
- **Rulebook:** "Harvesters lie above the charter. Goods go in the charter's storage spaces."
- **Source:** design/Charter.dc.html:37-38 prints a boxed panel titled "Harvesters" on the charter, beside
  "Treasury". components.md:18 says "Harvesters lie above the charter." The rulebook follows components.md, which
  disagrees with the component as drawn. This is minor and only about handling, but players will see the box.
- **Correct text:** say "on the charter's Harvesters space", or have the designer settle which one is meant. The same
  applies to the figure brief at line 340 ("Above the charter, 2 harvesters").

### W6. Bandit figure brief (line 1136): says three settlements and lists two
- **Rulebook:** "Three settlements touch the hex: a village with a TW marker, a town with HH and CC markers."
- **Correct text:** "Two settlements touch the hex: ..." Or add the third settlement.

---

## 2. MISSING

### M1. A new marker may be used at once
- **Source:** rules-draft.md:139: "A marker may be used as soon as it is placed." engine/game.py:1055-1078: the
  harvest reads the board as it stands after the build in the same turn. Nothing in the engine delays a new marker.
- **Rulebook:** nowhere. A player who knows 1830, where a token does not route until its placement step is over, or
  who thinks of a "build then harvest next OR" cadence, could think a village built this turn can't be harvested this
  turn. They could also think a slot just bought doesn't yet extend the network or join two settlements.
- **Proposed rule (after 10.1.4):** "A marker may be used as soon as it is placed: the settlement can be harvested,
  and counts for the network and price caps, in the same turn."

### M2. All 8 companies at every player count
- **Source:** rules-draft.md:9: "All 8 companies are used at every player count."
- **Rulebook:** 1.1.2 says "8 companies". It never says that none are removed for 3 players, as many 18xx games do.
- **Proposed rule (after 1.1.1):** "All 8 companies are used with 3, 4 or 5 players."

No other rule in rules-draft.md is missing. Each draft sentence was traced to a rulebook rule; the only draft text left
out is the parenthetical "'Fails' and 'goes bankrupt' mean the same" (rules-draft.md:175), which is not needed because
the rulebook says only "close".

---

## 3. INVENTED

None of the additions changes play against the sources. Each is either physical handling or something the engine
does that the draft does not state. They are listed so the designer can see what the rulebook adds.

**Engine-supported additions (they change or fix play; designer should confirm):**
- **5.2.6** "A player may not bid more than their cash." engine/game.py:382-383. The draft is silent. Standard and
  harmless.
- **6.1.4** "A player who passes may act again on a later turn of the same SR." engine/game.py:421-431. Standard.
- **6.3.6** "Shares of a started company may be sold whether or not it has floated." engine/game.py:443-450 has no
  float check. The draft is silent. This is a real rule choice (some 18xx titles forbid it), so worth a designer
  glance.
- **9.1.3** "If the company does not build, trading ends when it harvests or pays." engine/game.py:689-697.
- **9.2.3** Buy the stock, then import the rest, in one purchase. engine/game.py:704-716.
- **10.7.4** "A home placed by an upgrade must take the new slot." engine/game.py:941-945.
- **12.3.4** "... the company closes at once, and its turn ends." engine/game.py:1095-1097.
- **13.1.8** "A company may sell its last harvester to another company. It then has no harvester." The engine allows
  it (game.py:813-827 has no check on the seller). The draft's "(Nothing in this game could force a company out of
  owning none, so it isn't allowed.)" (rules-draft.md:169) is a reason for the forced purchase and does not forbid the
  sale, but a reader could take it as forbidding a company from ever having none. Designer should confirm the rule is
  wanted.
- **13.2.6** "... including the money from shares they sold." engine/game.py:1159-1170: the president's cash moves
  only if it, with the treasury, covers the price. Consistent.
- **14.3.2** Adds "harvesters and privates" to what counts for nothing. The draft names only treasuries and goods
  (rules-draft.md:7). engine/game.py:264-265 (worth) agrees.
- **15.1.4** "A bribe is at least $1." engine/game.py:563-564.

**Harmless physical handling (no change to play):** 1.3.3, 1.3.4, 2.5.2, all of 2.6.1 (shuffle face down, round marker
on SR, privates laid out in order), 3.2.5 "The face does not change afterward", 3.3.5, 4.4.3, 4.5.2 steps 4 and 6,
6.6.3 and 6.6.4 (par disc and token placement, consistent with design/SharesBoard and components.md), 8.3.6 (turn the
token after step 5; matches the token's "back once operated", design/Tokens.dc.html, and engine/game.py:1090), 9.2.1
"1 at a time", 15.2.4 "shuffle all 24".

**Small inconsistency inside the handling text:** 2.6.1 step 5 puts the 4 markers "beside the board", while 4.4.3
says free markers wait on the charter, and design/Charter.dc.html:28 prints 4 marker spots on the charter (one
labeled "Home"). Suggested setup wording: "...its 4 markers on its charter's marker spaces, and its share price token
beside the stock market." The rulebook never mentions the charter's "Home" spot. Rule 4.4.3 could say "The first
marker placed comes from the spot marked Home."

---

## 4. AMBIGUOUS

### A1. 6.1.2 / 6.7.1: does a player who sells and then passes count as passing?
- **Rulebook:** 6.1.2: "1. Sell any number of shares ... 2. Buy 1 share ..., or start 1 company, or pass". 6.7.1: "The
  SR ends when every player passes in succession."
- **Reading 1:** selling and then choosing "pass" in step 2 is a pass, so the round can end on it.
- **Reading 2:** a pass is a turn with no action; a turn with a sale is not a pass.
- **Sources:** engine/game.py:421-431 and 468-476: a sale sets "acted", and the following pass resets the pass count to
  0. This is reading 2, the 18xx norm. The draft's "Round ends when all pass in succession" (rules-draft.md:31) is
  silent on the case.
- **Proposed text (6.7.1):** "The SR ends when every player, in turn, passes without selling. A player who sells and
  then buys nothing has not passed."

### A2. 6.1.3 contradicts 15.1.3 (when the bribe is made)
- **Rulebook:** 6.1.3: "Buying a share or starting a company ends the player's turn." 15.1.3: "on their turn, after
  they buy, sell or pass, a player may bribe the bandit".
- If buying ends the turn, there is no "after they buy" in which to bribe. The draft (rules-draft.md:213) says "after
  you buy, sell or pass". The engine lets the bribe come first: a bribe does not end the turn (game.py:555-571), and a
  buy does (game.py:517). The player aid lists the order "Sell; Buy 1 share, or start a company; Bribe the bandit
  (variant)" (design/PlayerAidFront.dc.html).
- **Proposed text (15.1.3):** "In each SR but the first, a player may, as the last part of their turn (after buying,
  selling or passing), bribe the bandit or raise their bribe. Rule 6.1.3 does not stop this." Alternatively, add to
  6.1.3: "(In the bandit variant, the player may still bribe, rule 15.1.3.)" Also flag for the designer that the
  engine's order differs (bribe before buying).

### A3. 6.7.4: does starting a company count as "buy" for priority?
- **Rulebook:** "The player to the left of the last player to buy or sell a share in this SR takes the priority
  marker."
- Starting buys a certificate, but the rulebook treats "start" separately from "buy 1 share" throughout chapter 6
  (6.1.2, 6.1.3, 6.2.3). engine/game.py:538 sets the last actor on a start: it counts.
- **Proposed text:** "... the last player to buy a share, start a company or sell ..."

### A4. 11.2.4 / 11.2.5: "a hex ... that the settlement has not worked": the settlement, or this company at it?
- **Rulebook:** 11.2.4: "takes 1 good from a hex there that the settlement has not worked in this OR". 11.2.5: "not yet
  worked from it in this OR".
- **Reading 1:** the settlement as a whole. If CC worked a hex at a shared town, HH can't.
- **Reading 2:** this company, from that settlement.
- **Sources:** rules-draft.md:145: "at most once per company per OR ... what other companies harvest doesn't matter".
  engine/board.py:173-201 tracks worked hexes per company per harvest. Reading 2. Rule 11.2.6 and 11.2.8 say so, but
  11.2.4 as worded invites reading 1.
- **Proposed text (11.2.4):** "... a hex there that the company has not yet worked from that settlement in this OR."

### A5. 13.2.3 steps 2-4 against 13.2.6: has the president's cash already gone?
- **Rulebook:** step 2: "If the treasury is still short, the president pays the rest from their cash." Step 3: "If the
  president's cash is still short, the president sells shares ..." Step 4: "If the company still cannot pay, it
  closes." 13.2.6: "the president keeps all their own cash".
- Step 2 can be read as paying cash into the treasury first. Then 13.2.6 would mean getting it back, or would conflict
  with step 2.
- **Source:** engine/game.py:1154-1170: the president's money moves only once cash (after any sales) covers the whole
  shortfall. The draft: "The president keeps all their own cash" (rules-draft.md:173).
- **Proposed text (step 2):** "If the treasury is still short and the president's cash covers the rest, the president
  pays it." Step 3: "If not, the president sells shares ... until their cash covers the rest, then pays it."

### A6. 8.4.3: "may do nothing ... except pay $0"
- **Rulebook:** "A company may do nothing in its turn except pay $0 in step 5."
- This contradicts 8.4.2's exceptions (it must build its home and must buy a harvester if it has none) and step 7
  storage. The draft only says "Doing nothing in a turn is allowed" (rules-draft.md:175).
- **Proposed text:** "Apart from those exceptions and step 7, a company may do nothing in its turn but pay $0 in
  step 5. Its share price token then moves left 1."

### A7. 5.4.9 / 5.4.10: may Migration or Population Explosion place a home?
- **Rulebook:** they upgrade a settlement "in its network". Rule 10.2.6 says a company with no marker has no network,
  so these can't make a home. The rulebook follows the card text (rules-draft.md:190-191, design/Privates.dc.html).
- **Engine:** game.py:900-903 and 1042-1047: with no home, every settlement on the island is in range, and the free
  upgrade places the home marker. Migration as a home is allowed from green.
- The rulebook is consistent with the draft, but the engine does more. Designer should confirm. If the engine is
  intended, add "Migration and Population Explosion may make a home by upgrade from green (rule 10.7.3)", like 5.4.8
  for Settlers.

### A8. 9.1.2 together with Highway Team after the build
- 9.1.2 ends trading at the build action. 5.4.6 lets Highway Team come "before or after the build action". Neither
  says whether trading may resume between Highway Team and the build when Highway Team comes first. The engine
  (game.py:1028-1032) does not set "built" for Highway Team, so trading continues until the real build. A one-line
  note would help: "Using Highway Team does not end trading."

---

## 5. Cross-reference and term errors

- **15.2.3, 15.2.4:** "[deal]{.term} 19 to build the island" and "[deal]{.term} again" mark the tile-dealing verb as the
  glossary term Deal ("a trade of goods between 2 companies in step 1", 9.3.1). Remove the `.term` markup from both.
- **Glossary "Private auction (1.2.1)":** points to the sequence-of-play mention. The defining rules are section 5.2.
  Use 5.2.1.
- **Glossary "Priority (5.2.11)":** 5.2.11 covers only the first SR. The general rule is 6.1.1 and 6.7.4. Cite 6.1.1.
- **Glossary "Bank: holds all money not with players or companies (2.5.1)":** that definition is in 2.5.2, not 2.5.1.
- **Glossary "Marker: a company's 10 mm disc on the island (2.3.6)":** free markers are on the charter (2.3.8, 4.4.3).
  Write "a company's 10 mm disc".
- **Glossary "Connected":** "each in the network reached from the other". 10.2.5 says "one is in the network reached
  from the other". The meaning is the same, but use one wording.
- **Figure brief at line 754:** "as in the example above 8.5.6". The example sits after rule 8.5.6. Say "as in the
  example above" or "the example after 8.5.6".

All other rule, section and chapter citations in the text (about 60) were checked and point to the right rule.

---

## Verdict

The rulebook is accurate on substance. Every number agrees with data/*.json and the printed components, every
draft rule is present except one ("a marker may be used as soon as it is placed"), and where the draft is silent it
follows the engine and says so in open-questions.md. The one real error a player would meet is the second harvest
example, which adds 3 + 1 + 3 to 8 instead of 7 (W1, repeated in its figure brief); fix it before printing. The rest
are wording problems:
- absolute statements that the forced-purchase sale, storage, privates and bandit contradict (W3, W4, A6);
- a price-move row that misstates withholding (W2);
- an internal clash between "buying ends the turn" and "bribe after you buy" (A2);
- whether "sell then pass" counts as a pass (A1);
- whether the worked-hex limit is per settlement or per company (A4);
- the forced-purchase steps that imply the president pays before knowing whether the company survives (A5).

The additions without a draft source are all either physical handling or what the engine does. The ones worth the
designer's confirmation are selling shares of an unfloated company (6.3.6), selling a company's last harvester
(13.1.8), and the engine's broader use of Migration as a home (A7). With W1 to W4 fixed and A1, A2, A4 and A5
reworded, the rulebook can be trusted as a faithful statement of rules-draft.md.
