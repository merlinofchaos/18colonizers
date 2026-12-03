# Rulebook: questions for the designer

Collected while writing and reviewing the rulebook. Nothing here has been decided: the rulebook states each rule as
far as rules-draft.md supports it, and where the draft is silent it follows the engine (file:line given). Each
entry needs a yes or a correction. Rule numbers refer to rulebook/rulebook.md.

## From the first draft (writer)

### Marked [CHECK] in rules-draft.md (the rulebook uses the draft's current value)
- **3.4.2, 3.4.5** The harvester limit is checked before a purchase rusts anything, and discarded harvesters leave the game. The engine does the same (OPTIONS limit_before, discards_to_bank, game.py:22-23).
- **6.2.4** A player may hold up to 60% of a company outside the yellow zone. The engine refuses any purchase over 60% or over the certificate limit (strict_limits, game.py:478-487). playtest-sheet.md item 1 still says the game only warns.
- **7.2.1, 7.2.2, 7.5.2** Where the B spaces sit, how moves turn at the row ends, and dropping 1889's orange zone.
- **9.3.3, 9.3.5, 9.3.6** Deal limits: only the operating company, only in step 1, never with players, at least $1 if goods move one way, and no promises.
- **10.7.3** Homes may go on coast corners that touch only 1 hex (one_hex_homes, game.py:20).
- **11.2.4** Each settlement a harvester visits must give at least 1 hex.
- **13.2.5** The only shares that change hands in an OR are those sold in a forced purchase.
- **14.3.1** Final score is cash plus shares at market price.

### Edge cases the draft leaves open (written as the engine does them)
- **6.7.4, 15.1.5 Bribe and pass.** A player who bribes and then passes still counts as passing for ending the SR (game.py:421-431, 555-571), so bribes alone never keep the round going. The other option is to count a bribe as acting.
- **8.3.1–8.3.5 Operating order.** The engine picks the next company each time a turn ends, from those not yet operated (game.py:658), so a price change during the OR (a forced sale) changes the order. 8.3.3 (higher row first) comes from game.py:310 and the playtest sheet; it may never come up.
- **10.6.3 Slot fee split.** Split rounded down; the remainder stays with the bank (game.py:971-972). $100 among 3 companies leaves $1 with the bank.
- **10.7.9 No home possible.** If no corner is open for a home, or the company cannot afford a village, the engine lets it go on without a home (game.py:292). The draft says the home is a "must".
- **10.1.2 Spent goods.** Goods spent on a build go to the supply, not the market stock (game.py:855-857).
- **13.2.3 step 3 Forced sales.** The president sells only until the shortfall is covered (game.py:1154-1179). The draft's "(all the president is able to sell)" could mean selling everything.
- **13.2.2** A company with no harvester may meet the forced purchase by buying one from another company (game.py:792-802, 1241-1245).
- **14.2.1, 14.2.4 Broken bank.** The bank breaks at $0 or less (game.py:249) and keeps paying in full past zero. "Players keep a written count of what it owes" is the writer's wording.
- **6.4.2, 6.4.4, 4.1.5 Change of president.** On a tie among other players, the first to the old president's left becomes president (game.py:300-306). The 2-shares-for-the-certificate swap, and the president's certificate never going to the pool, are the physical procedure; they match the engine's counting.
- **7.2.4** A token with no space below does not move when shares are sold (game.py:460), so a sale can never put a company into B (7.5.4).

### Not settled anywhere (left out of the text)
- Ties for the winner.
- Whether players may sell or trade privates to each other. The engine has no way to do it; the rulebook says only that companies may not own them.
- What happens if the goods cubes run out. Harvests and Importer assume an unlimited supply.
- Running out of villages, roads or 4+4 cards. 2.1.3 and 3.2.7 say "use a substitute" (writer's wording).

### Where the draft, the components and the engine disagree
- **End of an OR, share price stacks.** The draft says "turn the share price stacks over" (reverses each stack). The resource market says "Flip stock market tokens". components.md says tokens flip back "at the start of the next OR". The engine never reorders a stack (game.py:310-316). The rulebook flips each token to its front at the end of the OR and keeps the order (8.5.1, 8.3.6).
- **Bonus goods.** The draft: a bonus must match a good "produced there". The engine: it must match a hex this harvester took at that settlement (board.py:205-206). The rulebook uses the draft's wording; the worked example satisfies both.
- **Bandit.** The engine allows moving the bandit off the island (game.py:593-614); the draft says "any hex or leave it". The draft gives the good to "any started company"; the engine allows only floated companies (game.py:626). The player aid says "any other company".
- **Player aid, front.** "First build must be a coastal village, or an open slot anywhere" leaves out that slots are from green only, and homes by upgrade.
- **Highway Team.** The card says "Lay 2 roads"; the engine allows 1 or 2 (game.py:1030). The card says "during the build step", the draft "before the harvest, before or after the build"; the engine treats Trade and Build as one step.
- **Private numbering.** The draft numbers privates 0–6; data/privates.json uses V1–V7. The rulebook uses 0–6.
- **playtest-sheet.md is out of date:** slot fees $40/$60/$100 there (the draft, data and charter: $40/$100/$200); harvester copies "10 4 3 2 3 2" there (data: 8 4 4 2 3 2); item 5 mentions privates owned by failed companies, but companies cannot own privates.
