# Rulebook: questions for the designer

Each question says what the rulebook does now. Answer "yes" to keep it, or give the rule you want. Rule numbers refer
to rulebook/rulebook.md. The technical notes in brackets are for whoever edits the engine.

## Stock Round and shares

1. **Can a player hold more than 60% of one company?** The rulebook says no: outside the yellow zone a player may hold
   at most 60%, and the engine refuses a purchase over 60% or over the certificate limit (5.2.4). The playtest sheet
   says the game only warns. Which is right? [game.py:478-487, strict_limits]
2. **Can a player sell shares of a company that has not floated yet?** The rulebook says yes (5.3.7). Some 18xx games
   forbid it. [the engine has no float check, game.py:443-450]
3. **When two other players tie for most shares and the president must change, is the new president the tied player
   closest to the old president's left?** The rulebook says yes (5.4.2). [game.py:300-306]
4. **When the presidency changes hands, does the new president give the old one 2 shares in exchange for the
   president's certificate, and may the president's certificate never go to the Bank pool?** The rulebook says yes to
   both (5.4.4, 3.2.5).

## Stock market

5. **Are the stock market's B spaces, the turns at the row ends, and the absence of an orange zone (as in 1889) final,
   as printed on the board?** The rulebook describes the board as printed (4.1.2, 4.3.2, 4.3.6).
6. **When shares are sold and the token is already at the bottom of its column, does it stay where it is?** The
   rulebook says yes (4.3.10), so a share sale can never put a company into a B space (4.5.2). [game.py:460]
7. **If a company's price changes in the middle of an OR (a forced share sale), does that change the order of the
   companies that have not yet operated?** The rulebook says yes: the next company is chosen each time a turn ends, by
   the prices then (6.3.4). [game.py:658]

## Deals between companies

8. **Are these the limits on deals?** Only the operating company makes deals, only in the Trade step, and never with
   players; a deal costs at least $1 unless goods go both ways; and a deal cannot promise anything for a later turn.
   The rulebook says yes to all five (7.3.1, 7.3.3, 7.3.5–7.3.7).

## Building

9. **May a home go on a coastal corner that touches only 1 hex?** The rulebook says yes (8.1.2). [one_hex_homes, game.py:20]
10. **Do goods spent on a build go to the supply, not back to the market stock?** The rulebook says the supply (8.2.3).
    [game.py:855-857]
11. **Is an open slot's fee always split evenly among the companies already there?** The rulebook says yes, and drops
    any rule for a remainder: a settlement with an open slot holds at most 2 other markers, and every fee splits
    evenly in two (8.7.3).

## Harvest

12. **Must every settlement a harvester visits give at least 1 good from its hexes?** The rulebook says yes (9.2.4).
13. **Must a town's or city's bonus good be a good this harvester took at that settlement, or may it be any good the
    settlement's hexes produce?** The rulebook says any good produced there, as the draft does. The engine allows only
    a good this harvester took there. [board.py:205-206]

## Harvesters

14. **Is the harvester limit checked before a purchase rusts anything, and do harvesters over the limit leave the game
    rather than go back to the bank?** The rulebook says yes to both (13.4.2, 13.3.4). [limit_before, discards_to_bank,
    game.py:22-23]
15. **May a company sell its last harvester to another company?** The rulebook says yes (11.1.8): the company is then
    forced to buy one in its own step 6. [game.py:792-827]
16. **In a forced purchase, may the company buy its harvester from another company instead of the bank?** The
    rulebook says yes (11.2.2). [game.py:792-802, 1241-1245]
17. **In a forced purchase, does the president sell only as many shares as needed to cover the shortfall?** The
    rulebook says yes (11.2.3). The draft's "all the president is able to sell" could mean selling everything.
    [game.py:1154-1179]
18. **Are forced-purchase sales the only shares that change hands outside a Stock Round?** The rulebook says yes
    (11.2.6).
19. **Do harvesters go on the Harvester spaces printed on the charter?** The rulebook says yes (3.5.2).
    components.md says they lie above the charter.

## Privates

20. **When a company uses another player's private (with the owner's agreement), may anyone pay the owner for it?**
    The rulebook is silent. Options: no payment, the owner only agrees; the president pays from their own cash; or the
    company pays from its treasury (14.3.3).
21. **If no one bids on a private until its price falls to $0, must the player with the first bid take it?** The
    rulebook says yes, they may not refuse (14.2.11). [game.py:397-401]
22. **Highway Team: does it lay 1 or 2 roads, or always 2?** The card says "Lay 2 roads"; the engine allows 1 or 2;
    the rulebook allows 1 or 2 (14.4.7). **And does using it end the Trade step?** The rulebook says no: only the
    company's build action ends trading. [game.py:1028-1032, 694-697]
23. **Should the private cards show a number?** The draft numbers them 0–6, the data files V1–V7, and the cards show
    none. The rulebook lists them 0–6 in auction order (14.1.2).

## Bandit (variant)

24. **May the winner move the bandit off the island?** The rulebook says "to any hex, or leave it where it is"
    (16.1.10). The engine also allows moving it off the island. [game.py:593-614]
25. **Which companies may receive the good the bandit takes: any started company, or only a floated one?** The
    rulebook says any other started company (16.1.12); the engine requires a floated one; the player aid says "any
    other company". [game.py:626]

## Bank and game end

26. **When the bank breaks, does it go on paying in full, with players keeping a written count of what it owes?** The
    rulebook says yes (2.6.3, 15.2.4). The written count is the writer's wording. [the bank breaks at $0 or less and
    keeps paying, game.py:249]
27. **Is a player's final score their cash plus their shares at the share price, with treasuries, goods, harvesters
    and privates counting for nothing?** The rulebook says yes (15.3.1, 15.3.2).

## Components

28. **If the box runs out of villages, roads or 4+4 harvester cards, do players use a substitute?** The rulebook says
    yes (2.1.3, 13.2.6). The alternative is that they are a limit, like the towns and cities.
29. **May players swap a large cube for 5 small ones whenever they need change, and is the price cube a separate small
    cube that never counts as a good?** The rulebook says yes to both (2.5.3, 2.5.8).

## To fix, no decision needed

- Player aid, front: "First build must be a coastal village, or an open slot anywhere" leaves out that a home may be an
  open slot or an upgrade only from green.
- playtest-sheet.md is out of date: its slot fees ($40/$60/$100; now $40/$100/$200), its harvester counts
  ("10 4 3 2 3 2"; now 8 4 4 2 3 2), and item 5 (privates owned by companies, which cannot happen).

## Decided

2026-12-03, written into rules-draft.md, the rulebook, the engine and the mod:
- The bribe comes last in a turn, after any buy, and is an action, not a pass (16.1.3, 16.1.4, 16.1.7).
- A company that cannot place its home closes at once (8.1.5).
- Migration and Population Explosion may make a home by upgrade (14.4.12).
- A face-down share price token arriving on a space goes on top, and each stack is turned over as a whole at the end of
  the OR (4.2.3, 12.1.1).
- Players with the same worth tie (15.3.3).
- Privates cannot be traded or sold between players (14.1.7).
- The goods cubes are a limit, 65 of each: no more of a good can be produced or imported when its cubes are all in play
  (2.5.7). The playtests peaked at 56 in play since the current export rules.
- Operating order ties: farther right, then top of the stack; there is no row rule (6.3.2, 6.3.3).
