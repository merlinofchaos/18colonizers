# Rulebook: questions for the designer

Collected while writing and reviewing the rulebook. Nothing here has been decided: the rulebook states each rule as
far as rules-draft.md supports it, and where the draft is silent it follows the engine (file:line given). Each
entry needs a yes or a correction. Rule numbers refer to rulebook/rulebook.md as renumbered by the edit of 2026-12-03.

## From the first draft (writer)

### Marked [CHECK] in rules-draft.md (the rulebook uses the draft's current value)
- **13.4.2, 13.3.4** The harvester limit is checked before a purchase rusts anything, and discarded harvesters leave the game. The engine does the same (OPTIONS limit_before, discards_to_bank, game.py:22-23).
- **5.2.4** A player may hold up to 60% of a company outside the yellow zone. The engine refuses any purchase over 60% or over the certificate limit (strict_limits, game.py:478-487). playtest-sheet.md item 1 still says the game only warns.
- **4.1.2, 4.3.2, 4.3.6** Where the B spaces sit, how moves turn at the row ends, and dropping 1889's orange zone.
- **7.3.1, 7.3.3, 7.3.5–7.3.7** Deal limits: only the operating company, only in step 1, never with players, at least $1 if goods move one way, and no promises.
- **8.1.2** Homes may go on coast corners that touch only 1 hex (one_hex_homes, game.py:20).
- **9.2.4** Each settlement a harvester visits must give at least 1 hex.
- **11.2.6** The only shares that change hands in an OR are those sold in a forced purchase.
- **15.3.1** Final score is cash plus shares at market price.

### Edge cases the draft leaves open (written as the engine does them)
- **5.7.6, 16.1.5, 16.1.6 Bribe and pass.** A player who bribes and then passes still counts as passing for ending the SR (game.py:421-431, 555-571), so bribes alone never keep the round going. The other option is to count a bribe as acting.
- **6.3.1–6.3.5 Operating order.** The engine picks the next company each time a turn ends, from those not yet operated (game.py:658), so a price change during the OR (a forced sale) changes the order. 6.3.3 (higher row first) comes from game.py:310 and the playtest sheet; it may never come up.
- **8.7.3 Slot fee split.** The engine splits rounded down, the remainder staying with the bank (game.py:971-972). No remainder can arise: a settlement with an open slot holds at most 2 other companies' markers (a city), and $200 splits evenly, so the rulebook drops the rounding sentence. Confirm.
- **8.1.5 No home possible.** If no corner is open for a home, or the company cannot afford a village, the engine lets it go on without a home (game.py:292). The draft says the home is a "must".
- **8.2.3 Spent goods.** Goods spent on a build go to the supply, not the market stock (game.py:855-857).
- **11.2.3 step 3 Forced sales.** The president sells only until the shortfall is covered (game.py:1154-1179). The draft's "(all the president is able to sell)" could mean selling everything.
- **11.2.2** A company with no harvester may meet the forced purchase by buying one from another company (game.py:792-802, 1241-1245).
- **2.6.3, 15.2.4 Broken bank.** The bank breaks at $0 or less (game.py:249) and keeps paying in full past zero. "Players keep a written count of what it owes" is the writer's wording.
- **5.4.2, 5.4.4, 3.2.5 Change of president.** On a tie among other players, the first to the old president's left becomes president (game.py:300-306). The 2-shares-for-the-certificate swap, and the president's certificate never going to the pool, are the physical procedure; they match the engine's counting.
- **4.3.10** A token with no space below does not move when shares are sold (game.py:460), so a sale can never put a company into B (4.5.2).

### Not settled anywhere (left out of the text)
- Ties for the winner.
- Whether players may sell or trade privates to each other. The engine has no way to do it; the rulebook says only that companies may not own them.
- What happens if the goods cubes run out. Harvests and Importer assume an unlimited supply.
- Running out of villages, roads or 4+4 cards. 2.1.3 and 13.2.6 say "use a substitute" (writer's wording).

### Where the draft, the components and the engine disagree
- **End of an OR, share price stacks.** The draft says "turn the share price stacks over" (reverses each stack). The resource market says "Flip stock market tokens". components.md says tokens flip back "at the start of the next OR". The engine never reorders a stack (game.py:310-316). The rulebook flips each token to its front at the end of the OR and keeps the order (12.1.1, 6.3.6).
- **Bonus goods.** The draft: a bonus must match a good "produced there". The engine: it must match a hex this harvester took at that settlement (board.py:205-206). The rulebook uses the draft's wording; the worked example satisfies both.
- **Bandit.** The engine allows moving the bandit off the island (game.py:593-614); the draft says "any hex or leave it". The draft gives the good to "any started company"; the engine allows only floated companies (game.py:626). The player aid says "any other company".
- **Player aid, front.** "First build must be a coastal village, or an open slot anywhere" leaves out that slots are from green only, and homes by upgrade.
- **Highway Team.** The card says "Lay 2 roads"; the engine allows 1 or 2 (game.py:1030). The card says "during the build step", the draft "before the harvest, before or after the build"; the engine treats Trade and Build as one step.
- **Private numbering.** The draft numbers privates 0–6; data/privates.json uses V1–V7. The rulebook uses 0–6.
- **playtest-sheet.md is out of date:** slot fees $40/$60/$100 there (the draft, data and charter: $40/$100/$200); harvester copies "10 4 3 2 3 2" there (data: 8 4 4 2 3 2); item 5 mentions privates owned by failed companies, but companies cannot own privates.

## From the reviews

Raised by the accuracy and learner reviews and not settled by rules-draft.md. The rulebook states each as the engine
does it.

- **5.1.3, 16.1.3 When the bribe comes.** The draft says a player bribes "after you buy, sell or pass", and the
  rulebook follows it, with 5.1.3 letting a bribe follow the purchase that otherwise ends the turn. The engine takes the
  bribe before the buy: a bribe does not end the turn (game.py:555-571) and a buy does (game.py:514-517). The player aid
  lists bribing third, after buying. Options: bribe last in the turn (draft, rulebook); bribe at any point before the
  buy or pass (engine).
- **14.4.12 Migration and Population Explosion as a home.** The cards say "a village within your network", and a
  company with no marker has no network (8.3.5). The engine lets a homeless company upgrade any settlement on the
  island with them, and the home marker takes the new slot (game.py:900-903, 941-945, 1042-1047). The rulebook follows
  the engine. Options: allow it, as for Settlers (14.4.9); or forbid a free home by upgrade.
- **3.5.2 Where harvesters lie.** The printed charter has 4 Harvester spaces (design/Charter.dc.html:37-38);
  components.md says harvesters lie above the charter. The rulebook follows the printed charter. Confirm.
- **14.3.3 Paying for another player's private.** The rulebook says the president of the operating company may use
  another player's private if its owner agrees, and that it closes whoever uses it (14.1.6, as game.py:1004-1053
  closes it). Neither the draft nor the engine says whether the president, or the company, may pay the owner for this.
  Options: no payment (the owner only consents); payment from the president's cash; payment from the treasury.
- **5.3.7 Selling shares of an unfloated company.** The engine allows it (game.py:443-450 has no float check); the
  draft is silent. Some 18xx titles forbid it. Confirm.
- **11.1.8 Selling a company's last harvester.** The engine lets a company sell its last harvester to another company
  (game.py:792-827 checks only the buyer's limit). The draft's "Nothing in this game could force a company out of
  owning none, so it isn't allowed" (rules-draft.md:169) explains the forced purchase but could be read as forbidding a
  company from ever reaching none. Confirm the sale is allowed.
- **14.2.11 A private at $0.** The engine gives it to the player with the first bid whether they want it or not
  (game.py:397-401), and the draft says that player "takes it". The rulebook says "must take it". Confirm that the
  player may not refuse.
- **14.4.7 Highway Team and trading.** The engine does not end trading when Highway Team is used (game.py:1028-1032);
  only the build action does (game.py:694-697). The rulebook says so. This is the same question as the existing
  Highway Team entry above; it is listed so the rule number is on record.
- **2.5.3, 2.5.7 Cubes.** The rulebook adds that players make change between large and small cubes freely, and that the
  price cube is a small cube that is not a good. The draft and engine do not mention either; the engine tracks prices
  apart from goods. Both are handling only. Confirm, or say if the price cubes come from a separate set.

