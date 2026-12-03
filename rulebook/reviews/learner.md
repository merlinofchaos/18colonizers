# Learner review: rulebook.md read cold

Reviewer stance: knows board games, has heard of 18xx, has never played one. Read only `rulebook/rulebook.md` front to back, and looked at the rendered PDF (which has no art yet: every figure is a "Figure to make" box, and the `figures/` folder is empty). Rule numbers below refer to the book.

---

## 1. STUCK

**1.1 The 8 companies are never named.** 1.1.2 says "8 companies", 2.1.1 lists "Charters | 8", and from 4.3 on the examples use TW, HH, CC, FH, SV and (in the bandit figure) AS. Nowhere does the book list the companies, their full names or their abbreviations. I could not tell whether there are only 6 named in the book by accident, or whether the abbreviations matter (do companies differ at all? fixed homes? colors?). Needed: a table in 2.1 or 4.1 listing all 8, with abbreviation and color, and the sentence "Companies are identical except for their name" if that is true.

**1.2 The stock market is never shown or described.** This was the biggest wall. Chapter 7 talks about "the space directly above", "the end of its row", "the left end of a row with a B space", "the outlined par space" (6.6.4), "the spaces printed yellow" (7.5.1), "The 6 rows that start at $50 or less" (7.5.2). The figures add "row 4, the '90p' space" (fig. at 6.3), "$125 (row 3)" (fig. at 7.4), "the $200 row (row 5)" (fig. at 7.2). I could not build a mental picture:
- Which way are rows numbered? Row 3 holds $125, row 4 holds $90, row 5 ends at $200. That does not fit either "row 1 at the top" or "row 1 at the bottom" in any way I could make consistent.
- The example at 8.3 has "TW at $100 on its par space, and CC at $100 in the top row", so a price appears in more than one place. Then how many columns/rows, and where are the par spaces?
- Where is the yellow zone? It drives two big rules (6.2.2, 6.2.4) and I have no idea whether it is low prices, high prices, or something else.

Needed: a full-page diagram of the stock market (or at least a printed grid of values with par spaces, yellow zone and B spaces marked), placed before 6.6. Without it I cannot do 6.6.4, 6.3.4 or 7.2 at the table.

**1.3 "Round track"** (2.6.1 step 10, 8.1.3: "The round marker shows the current round on the round track: SR, OR 1, OR 2, OR 3"). The component list (2.1.1) has no round track. Which board is it on?

**1.4 Price marker vs. price cube.** 2.4.6: "Each good has 1 price marker on its track." Setup 2.6.1 step 3: "place 1 small cube of each good on its starting price". The figure at 8.5 calls it a "price cube". Is the price marker an ordinary goods cube? Does it count as a good, and could it ever be harvested or bought? Say "a small cube of that color, used only as its price marker".

**1.5 Large cubes / making change.** 2.4.2: "A large cube is 5 goods of its color." No rule for making change (can I break a large cube at any time? does the market?). Small thing, but I stopped on it.

**1.6 Par discs: 24 of them** (2.1.1), but 6.6.3 places one per company. Are there 3 per company, or 4 copies of each of 6 values? Which disc do I pick? Say "4 discs of each par value; take the one showing your par".

**1.7 "home" used long before it is defined.** 3.3.3: "When phase 3 starts, towns may be built, and a home may be an open slot or an upgrade (section 10.7)." Also 5.4.6, 5.4.8, 8.4.2, 10.1.5, 10.3.4. Definition is at 10.7.1. I had to chase to chapter 10 in chapter 3.

**1.8 "yellow zone" used before it is defined.** 6.2.2 and 6.2.4 use it (with a cross-ref to 7.5.1, which only says "The spaces printed yellow"). Since the board is not shown (1.2), the cross-ref does not help.

**1.9 "rust"** appears in the harvester table header "Rusts in phase" (3.2.4) and 3.3.2 "Every harvester that rusts in this phase leaves the game". The word is only defined in the glossary. For a non-18xx player "rust" is jargon; one sentence would do: "A harvester rusts, that is, leaves the game, when the phase shown in its 'Rusts' column starts."

**1.10 Settlers as a home.** 5.4.7: "builds a village in its network at no cost", and 5.4.8: "Settlers may build the company's home village". But 10.2.6: "A company with no marker on the island has no network." So a home village cannot be "in its network". I assume the home rules of 10.7.3 (coast corner) apply instead, but the book does not say so.

**1.11 Private table column "Phase".** 5.1.2: "| # | Private | Price | Income | Phase |" with values "any phase / from green / from brown". I read "Phase" first as "when the private comes out" and only understood at 5.3.4 that it means when it may be used. Rename to "Usable".

**1.12 "player chosen at setup".** Fine, but 5.2.11 "the player who would have had the first bid on the next private takes the priority marker" made me count around the table. A direct wording ("the player to the left of the one who had the first bid on Population Explosion") is easier.

**1.13 Player aids** (2.1.1, 5 of them) are never described. What is on them? If the price-move and step tables are on them, say so; it changes how much I need to memorize.

---

## 2. MISREAD RISKS

**2.1 Withholding and the price move.** 7.3.1 table row: "Pays or withholds $0 | left 1". I first read this as "a company that withholds nothing" (i.e. pays $0 or withholds $0), and concluded that withholding a big sum would not move the price. Only 12.2.2 ("If the company withholds ... the total paid out is $0") and 12.3.1 ("moves by the total paid out") showed that ANY withhold moves left 1. A table will argue about this. Write the row as "Withholds, or pays $0 | left 1".

**2.2 A new company's first OR seems to always drop its price.** Putting 10.7.2, 8.4.2 and 13.2.1 together: in its first OR a new company has no harvester; it can only get one in step 6, after step 5. So it harvests nothing, has no proceeds, "A company with no proceeds pays $0" (12.2.9), and moves left 1. Every company's first OR is therefore a price drop. If that is intended, say it plainly in 10.7 or 8.4 (players will think they are doing something wrong). If it is not intended, something is missing.

**2.3 10.7.2 vs 10.7.9 vs 13.2.** 10.7.2: "It may do nothing after step 1 until it has [placed its home]." 10.7.9: "If no corner is open ... or the company cannot pay for a village, it continues its turn without a home." And 13.2.1 forces a harvester purchase in step 6. Reading 1: a homeless company stops after step 1 (no step 5, no step 6). Reading 2: it skips to step 5/6 and still must buy a harvester (the note after 10.7.9 implies this: "If the treasury cannot pay for one in step 6, the president pays"). 10.7.2's wording supports reading 1. Rephrase 10.7.2 as "it may not harvest or sell until it has" or similar.

**2.4 "A company may do nothing in its turn except pay $0 in step 5"** (8.4.3). I read it first as a prohibition ("may do nothing except..." = the only thing it may do is pay $0). It actually means "the least a company may do is...". Suggest: "A company may skip everything except step 5; it then pays $0 and its price moves left 1." But also this clashes with 8.4.2's "a company with no harvester must buy one" and "no home must build it": the "do nothing" turn is not available to those companies.

**2.5 Does selling then passing count as a pass?** 6.1.2 lets a player "Sell any number of shares ... or none" and then "Buy 1 share ..., or start 1 company, or pass". 6.7.1: "The SR ends when every player passes in succession." If I sell 3 shares and then pass, does my pass count toward ending the SR? A table will argue. 18xx players say "no, a sale is an action"; the book's wording says yes.

**2.6 Does starting a company count for priority?** 6.7.4: "The player to the left of the last player to buy or sell a share". 6.6.5 says starting "counts as the player's purchase for the turn", which suggests yes, but a reader may not connect them. Say "buy, sell or start".

**2.7 Using another player's private** (5.3.3: "if its owner agrees"). May the owner ask for payment? 9.3.5 says "Players never take part in a deal with their own cash", but that is about company deals. Can a company pay a player for the use? Is the private closed even though it was used for someone else's company? (5.1.7 says it closes "when its owner uses its ability", and here the owner is not the one using it.)

**2.8 Network uses other companies' roads.** 2.3.5 "Roads belong to no one; every company uses every road." Easy to miss; when I got to 10.2.1 ("along roads") I first assumed "its roads". Repeat it in 10.2.1.

**2.9 Two price tables for the share price** (7.3.1 and 12.3.1) say almost the same thing in different words ("Pays the share price or more" vs "at least the share price"; "Pays less than the share price" vs "more than $0 and less than the share price"). When two tables exist players compare them looking for a difference. Keep one.

**2.10 Private auction, price at $0.** 5.2.10: "the player with the first bid on it takes it for free". Must they take it, even if it pushes them toward the certificate limit? I read it as forced, but it might be an option.

**2.11 Upgrading someone else's settlement as a home.** 10.7.3: "From green, an upgrade of any settlement on the island, for its goods", and 10.7.4 "must take the new slot". Fine. But 10.5.6 says the upgrader "may place a free marker". For a home it must; a reader could carry over the "may".

**2.12 Selling the presidency example (6.4).** "Ann sells 2 shares ... Ben gives Ann his 2 shares for the president's certificate; Ann places 2 of her 3 shares in the Bank pool". The exchange gives Ann 3 single shares. It took me two reads to see that the 2 shares Ann "sells" are not the certificate. One extra sentence ("Ann now holds 3 single shares") would remove the doubt.

**2.13 Harvest "has not worked in this OR".** 11.2.4 says "a hex there that the settlement has not worked in this OR", and 11.2.6 adds "per company". On first read I thought other companies' harvests block mine. 11.2.8 clears it up, but only after. Put "by this company" into 11.2.4.

---

## 3. ORDER

What made learning harder:

- **Chapter 3 (phases, harvesters, rust, limits) comes before I know what a company, an OR or a harvest is.** I read a price table of harvesters with no idea why I would buy one. Move chapter 3 after the OR chapters (or after chapter 11), keeping only a one-line "the game advances through phases as harvesters are bought" in the overview.
- **Private abilities (5.3–5.4) come before building and networks (chapter 10).** Highway Team, Settlers, Migration and Population Explosion are written in terms of "network", "build action", "upgrade", "home". Keep 5.1–5.2 (what privates are, the auction) where they are; move 5.3–5.4 to after chapter 10 or to a reference page.
- **The stock market (chapter 7) comes after the Stock Round (chapter 6)**, but chapter 6 needs it (par space, yellow zone, moving down on sales). Put a short "the stock market board" section (with the diagram) before 6.
- **Home (10.7) is the last section of Building**, but it is the first thing every company does. Put it first in chapter 10, or create a "A company's first OR" section that walks through: buy goods, build home, no harvest, pay $0, forced harvester purchase.
- **End of OR (8.5, exports and price changes) comes before the steps (9–13).** Readers hit market mechanics before they have bought or sold a good. Move 8.5 after chapter 13.
- **Forced purchase (13.2)** is foreshadowed in 4.5.1, 8.4.2 and the note after 10.7.9 before it is explained. That is fine as long as each mention has the cross-ref (they do).

Order I would want:
1. Overview + a one-page "how a game flows" (SR, OR set, phases, end)
2. Components and setup (with the stock market diagram and company list)
3. Privates: what they are + auction
4. Companies, shares, starting, floating
5. Stock market board
6. Stock Round
7. Operating Round overview (order, 7 steps)
8. Steps 1–7 in order, with Home and "A company's first OR" at the start of Build
9. End of an OR (exports, prices)
10. Phases, harvesters, rusting, limits
11. Private abilities
12. Closing, game end, variants, glossary

---

## 4. MISSING EXAMPLES

Most needed (in order):

1. **The stock market board itself** (not an example, but nothing else works without it). The existing figure-todo at 7.2 shows only two corners; it does not replace a full diagram.
2. **A company's first OR, start to finish.** E.g. a company floats at $80 par with $800; in step 1 buys Meat $20, Bread $26, Iron $33 = $79; in step 2 places a home village on a coast corner; skips 3–4; pays $0 in step 5 and moves left 1; buys a 1 harvester for $40 in step 6; ends with $681. This one example teaches half the OR.
3. **A full first Stock Round turn sequence** with 3 or 4 players: who has priority, someone starts a company and chooses par, others buy, the company floats, everyone passes, sold-out check, who gets priority. There is a float example at 4.3 but nothing that walks the SR turn loop.
4. **Road building and network growth.** Two roads from a home village, then a village 2 corners away (distance rule 10.4.1). No figure-todo covers road placement or the village distance rule; the hex/corner figure at 2.2 could be extended.
5. **Price cap as text** (7.4). Only the figure-todo at 7.4 has the FH case; put it in an example box too.
6. **Open slot fee split** (10.6.3): $100 town slot with 2 companies there, each gets $50; a city with 2 markers gets $200 split $100/$100; a village with 1 marker gets $40.
7. **Upgrade of another company's village** (10.5.3–10.5.6): who ends up with which slots.
8. **Two harvesters visiting the same settlement** (11.2.6, 11.3.4): show the second harvester needing a different hex, and both collecting the bonus.
9. **Forced purchase** (13.2.3): treasury short, goods sold, president pays, president sells other shares.
10. **A deal** (9.3) and a step-4 sale to another company (12.1.3), showing money moving between treasuries and when it counts as proceeds.
11. **Phase change with rusting and discarding** (3.3, 3.4): buying the first 2+1 rusts all 1s; a company at 4 harvesters in phase 4 discards to 3.
12. **Priority after an SR** (6.7.4).

Existing figure-todos that would help most, ranked:
1. Setup for 4 players (2.6) - I could not picture the table.
2. Network with a blocking settlement (10.2).
3. Harvest worked example (11.3).
4. Stock market corners (7.2) and price cap (7.4) - helpful, but only after a full board diagram exists.
5. Charter mid-game (4.4) - shows storage and limits at a glance.
6. Share sale (6.3).
7. Village / town / city (2.3) and hex / corner / edge (2.2).
8. End-of-OR resource market (8.5).

Small faults in the figure briefs: the bandit figure (15.1) says "Three settlements touch the hex" but lists two, and introduces a company "AS" that appears nowhere else. The figure at 6.3 says "row 4, the '90p' space" with no definition of row numbering.

---

## 5. TOO MUCH

Passages I skimmed because they repeat:

- **OR-set length** is stated three times: 1.2.5, the 3.1.5 table ("ORs per set") and 8.1.1. Keep the table in one place.
- **Storage limit** in 3.1.5 and 13.3.1.
- **"Must have a marker on the island"** for deals/trades: 5.4.3, 9.3.7, 10.7.6, 10.7.7, 12.1.3, 13.1.6. State once as a general rule ("A company with no marker on the island takes part in no deals, sales or harvester trades") and drop the rest.
- **Share price moves**: 7.3.1 and 12.3.1 (see 2.9).
- **Bank breaks**: 2.5.3 and 14.2.1.
- **Prices don't change while trading**: 2.4.9 and 9.2.6.
- **Exports**: the budget/ceiling rule (8.5.2) and the export table (8.5.3) say the same thing. Players need only the table; the budget formula is designer's notes.
- **Private phase restriction**: 5.1.2 table and 5.3.4.
- **Private income stops in phase 5**: 3.3.4 and 5.1.5.
- **"The company and the X are arbitrary."** ends every example. After the second one I skipped it; it reads as boilerplate and is the only thing in the examples that is not about the rules. Cut it, or say once in 1.3 "Names and numbers in examples are illustrative".
- **3.2.3** "A harvester's phase is the phase number on its card." Not needed.
- **2.1.3 + note** (villages/roads not limited; playtests never needed more than 7 villages or 24 roads): fine, but the note belongs in designer's notes.
- **13.2.5** "The shares sold in a forced purchase are the only shares that change hands in an OR" - true and useful once, but it sits among the forced-purchase steps where it breaks the flow.
- **The glossary** is good and should stay, but it adds facts not in the rules (e.g. "Marker: a company's 10 mm disc"); move such facts into 2.1.

Not too much, but belongs in reference: 5.4 abilities (put on the private cards and player aid), 8.3.2–8.3.4 tie-breaks, 7.2 edge-of-board moves.

---

## 6. AFTER READING

Could I set up? **Almost.** I could build the island, the resource market, the harvester stack, deal cash and run the private auction. I could not place things on the stock market or the round track without seeing the boards, and I would not know which charters are which.

Could I play the first SR? **Mostly yes**, once someone shows me the stock market (to place the token on the par space). Rules for buying, starting, floating and passing are clear.

Could I play the first OR? **Yes, with hesitation.** The 7 steps are clear and the harvest rules are well written. The first-OR flow (home, no harvester, $0 payout, forced buy) has to be assembled from 4 chapters, and I would stop at 10.7.2 vs 10.7.9.

Questions I would still ask someone:
1. What are the 8 companies called, and are they all the same?
2. Can I see the stock market? Where are the par spaces, the yellow zone and the B spaces, and how are rows numbered?
3. Where is the round track?
4. Is the resource market's price marker an ordinary goods cube?
5. How do large cubes make change?
6. Does every new company really pay $0 and drop left in its first OR because it has no harvester yet?
7. If a company cannot build its home, does it still go on to step 5 and step 6 (and the forced harvester)? 10.7.2 says it may do nothing after step 1.
8. Does withholding a large sum move the price left? (7.3.1 wording)
9. If I sell and then pass in an SR, does my pass count toward ending it?
10. Does starting a company count as a purchase for the priority rule?
11. Can a company or a player pay for the use of another player's private, and does the private close?
12. How does Settlers build a home village "in its network" when a company with no marker has no network?
13. When a private's price falls to $0, must the first bidder take it?
14. What is on the player aid?
