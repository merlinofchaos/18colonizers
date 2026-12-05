# 18Colonizers: rules, release candidate 3

**[OPEN]** marks something not decided; the value shown is a placeholder so you can play. **[CHECK]** marks a choice made to fill a gap that the designer hasn't approved. Open questions for the designer are gathered in `rulebook/open-questions.md`.

## 1. Object

The player with the most cash plus shares at their market price at game end wins **[CHECK]** (company treasuries and goods count for nothing). Players with the same total tie. Companies build settlements on an island, harvest goods with harvesters, and sell them into a shared market.

Players: 3 to 5. Test with 4 players. All 8 companies are used at every player count.

## 2. Parts

- **Island**: a hexagon of 19 hexes (rows of 3-4-5-4-3), one good each, dealt randomly, sea around it, no ports. Other shapes are planned as variants.
- **Goods**: brick, lumber, bread, iron, gold (in order of rarity). Tiles on a 19-hex test island **[OPEN]**: brick 5, lumber 4, bread 4, iron 3, gold 3.
- **Settlements** (generic, no owner) on corners, **roads** (generic, no owner) on edges.
- **Company markers**, 4 per company. Each company holds nothing on the map but markers.
- Harvester cards, share certificates, charters, resource market, stock market, private cards.
- **Goods** are cubes in five colors: small cubes are one good, large cubes five. The cubes are a limit: when every cube of a good is in play, no more of that good can be produced or imported until some return to the supply. A set is 65 of each good: 25 small cubes and 8 large ones (plus 1 small cube as its price cube).
- **Money** is not included: use poker chips, about $12,000 in all, including $1s.

## 3. Companies

- 10 shares: one 20% president's certificate and eight 10% shares. Most shares makes you president.
- **Full capitalization**: a company floats when 60% is sold, and takes 10 times par into its treasury.
- Par values: $65 / $70 / $75 / $80 / $90 / $100.
- Markers: 4 per company. One marker per company per settlement.
- **Harvester limit**: 4 in phases 1 to 3. 3 in phase 4. 2 from phase 5. A company at its limit cannot buy a harvester. Over the limit after a phase change: discard down **at once**, whoever's turn it is (the president chooses; discards leave the game **[CHECK]**). The limit is checked before the purchase, so a company at its limit can't buy even a harvester that would rust its others **[CHECK]**.

## 4. Stock round

In turn, a player may sell any number of shares, and **then** buy one share or start (par) one company. Buying ends the selling. A company a player has sold in a stock round can't be bought back by them in that round. A player over the certificate limit must sell down to it on their turn, if they can, before buying or passing (not in the first stock round, when nothing may be sold). Round ends when all pass in succession. Nothing may be sold in the first stock round.

Stock market: 1889's with two more rows on top (to $450), with a zone (B, below) where a company closes. **Price caps:** to enter a space of this price or more, by paying or by selling out, a company needs markers in (its own settlements or anyone's):

| Price | Needs |
|---|---|
| $110 | one town or city |
| $140 | two towns or cities |
| $200 | three towns or cities, at least one of them a city |
| $350 | four settlements: at least three of them towns or cities, and two of them cities |

Each settlement counts once: a city is one of the towns or cities, not two. Each step is checked by itself: one that isn't allowed isn't taken, and the rest of that move is lost. A cap never moves a price down.

Certificate limit: 20 / 16 / 13 at 3 / 4 / 5 players. Bank: **$12,000**. Pool limit 50%. A player may hold at most 60% of a company outside the yellow zone; in the yellow zone there is no limit. A player who holds more than 60% of a company that has left the yellow zone must sell it down to 60% on their turn in a stock round, before buying or passing. Priority goes to the player after the last to buy, sell or bribe the bandit.

Shares are bought from the IPO at par or from the pool at the market price. Any number may be sold together: all are paid at the price before the sale, and then it falls one space for each share. A block may include the presidency, if someone else has 20% to take over.

Players may not sell a company's president certificate so that nobody is president.

At the end of a stock round, each company whose shares are all in players' hands (none in the IPO or the bank pool) moves its share price up one space, highest price first.

Starting cash **$2,400 in total** ($600 each with 4 players).

Par spaces are marked *p*. Yellow (*y*) is kept from 1889: those certificates don't count against the certificate limit. A company whose token enters **B** closes.

```
    90 100 110 125  140 155 175 200 225 255 285 315 350 390 450
    80  90 100 110  125 140 155 175 200 225 255 285 315 350 390
    75  80  90 100p 110 125 140 155 175 200 225 255 285 315 350
    70  75  80  90p 100 110 125 140 155 175 200 225 255 285 315
    65  70  75  80p  90 100 110 125 140 155 175 200
    60  65  70  75p  80  90 100 110 125 140
    55  60  65  70p  75  80  90 100
B   50y 55  60  65p  70  75  80
B   45y 50y 55  60   65  70
B   40y 45y 50y 55   60
B   30y 40y 45y 50y
B   20y 30y 40y 45y
B   10y 20y 30y 40y
```

- **[CHECK]** B sits left of the rows that start at $50 or less. In the rows above, a left move from the left edge goes down a row instead, as in 1889. A right move from the end of a row goes up a row instead; from the top row's last space it stays. The board shows both turns with arrows.
- **[CHECK]** 1889's orange zone is dropped: its spaces (30, 20 and 10) are yellow.
- A company whose token enters B closes (section 9).

## 5. Operating rounds

Number per set: **1 in yellow, 2 in green, 3 in brown**, fixed when the set starts. At the start of each operating round:

1. **Private income** is paid.
2. Companies operate in descending share price order; at the same price, the one further right, then the one on top of the stack. A share price token that has just operated is flipped face down, and if it moves onto a space with others it goes on top of them. A token moved face up (a share sale in a stock round, or a new company placed at par) goes under the tokens already there.

At the end of each operating round:

1. Turn each share price stack over as a whole: the order reverses, so the first to arrive is on top, and every token is face up again. Example: HH sits on top of MB at $65. HH operates first, moves to $70 and is flipped. MB operates, moves to $70 and goes on top of HH. Turning the $70 stack over puts HH on top and MB under it.
2. **Exports.** For each good, the market exports floor(budget / price) goods, if the price is at or below the ceiling:

   | Phase | Budget per good | Ceiling |
   |---|---|---|
   | Yellow | $20 | $20 |
   | Green | $60 | $20 |
   | Brown | $250 | $25 |
3. **Price changes.** Each good's price moves by what is left of it:

   | Left in stock | Price |
   |---|---|
   | none | up two steps |
   | 1 or 2 | up one |
   | 3 to 7 | stays |
   | 8 to 14 | down one |
   | 15 or more | down two |

### A company's turn

1. **Trade.** Buy from and sell to the market, as much as you like, before building (a good the market has none of may be imported at $60 each): there is no trading after the build, apart from selling harvested goods in step 4. Proceeds and costs use the company treasury. Prices do not move.
   - **Deals with other companies.** The operating company may buy, sell or swap goods with any other company if both presidents agree, including when one player is president of both. Any price, and goods for goods is allowed. Money moves between the two treasuries.
   - **[CHECK]** Only the operating company may make deals, only in this step, and never with players. Money prices are at least $1 per deal unless goods change hands both ways. Only goods and money the companies hold now may change hands. A promise about a later turn may be made, but it is not binding.
2. **Build**, one action (section 6).
3. **Harvest** (section 7).
4. **Sell.** Of the harvested goods (not goods held from before), sell any, all or none, to the market or to other companies. Another company pays whatever its president agrees to, at least $1, from its treasury, and that is part of the proceeds. Unsold goods stay with the company.
5. **Pay or withhold.** The company **pays all of the proceeds or withholds all of them**; it can't pay a part. Withheld proceeds all go to the treasury, and the total paid out is $0. Proceeds that are paid are divided by 10 shares, rounded down, and paid on every share players hold, and to the company for shares in the bank pool. The company keeps the remainder: from $157 it pays $150 and keeps $7. Share price moves by the total paid out, without that remainder:

   | Total paid out | Move |
   |---|---|
   | $0 | left once |
   | more than $0, less than share price | no move |
   | at least share price | right once |
   | at least twice share price | right twice |

   As in 1830: unsold shares in the IPO are paid nothing, and shares in the bank pool pay the company's treasury.
6. **Buy harvesters**, from the bank or from other companies, up to the limit (section 8). Forced purchase if you own none.
7. **Storage.** A company holding more than **3 goods in yellow, 5 in green, 7 in brown** gives up the excess, of its choice, to the market for nothing. The limit in force when the turn ends applies, and it matters only at the end of the company's own turn: a deal on another company's turn may take it over.

## 6. Building

One action per company per OR, paid with goods the company already holds. Goods are bought, or **imported at $60** when the market has none, only in the Trade step: that is why trading comes before building.

| Action | Cost | Notes |
|---|---|---|
| Roads | brick + lumber | **one or two roads**, for one brick and one lumber together. Each on an edge that connects to your network; the second may extend the first. |
| Village | brick + bread + iron | on a corner, with no settlement adjacent. Your marker goes in its slot, so a company with all four placed can't build one. |
| Upgrade village to town | brick + lumber + bread + gold | from green. Adds a slot. There are **6 towns**. |
| Upgrade town to city | brick + bread + 2 iron + gold | from brown. Adds a slot. There are **3 cities**; the town goes back to the supply. |
| Buy an open slot | $40 village, $100 town, $200 city | place your marker. No goods. The fee is paid to the companies with markers there, split equally (to the bank if there are none). |

- **Upgrade** (by anyone connected to it): you may put a free marker in the new slot if you have none there. If you already have one, the slot stays open.
- **Connection**: along roads from a settlement with your marker. A settlement with no open slot, where you have no marker, blocks: you may end there but not pass through. An empty slot does not block.
- **Home**: a new company has no network. Its first build **must** be its home, in its first operating round, and it may do nothing after the Trade step until then. Until it has a marker on the board other companies can't deal with it. On its own turn it may make deals with companies that have a home, but no deal, purchase, sale or payment may leave it unable to pay for a village. (The harvester isn't protected: if the treasury can't pay for one, the president must.) The home is: a village on any legal edge-of-island corner, including those touching one hex **[CHECK]** (the first phase's only choice), or from green an open slot (pay the fee), or an upgrade of an existing settlement (pay the goods, free marker). It pays the normal price. A company that has no home and no way to place one (no legal coastal corner free, and before green no open slot or upgrade either) closes at once. Migration and Population Explosion may make the home by upgrading a settlement.
- A marker may be used as soon as it is placed.

## 7. Harvest

Each harvester X+Y visits up to X of your settlements, all connected to each other (as above), each settlement only once per harvester. It must harvest one good, from a hex that settlement hasn't worked this OR, at each settlement it visits (so a settlement whose hexes have all been worked this OR cannot be visited), then up to Y extra goods spread over those settlements as you choose, each from a different hex at that settlement.

- Each settlement works each of its hexes at most once per company per OR. Two settlements of a company may both work a hex they share, and what other companies harvest doesn't matter.
- **Bonus**: each town visited gives 1 extra good matching one this harvester produced there; each city gives 2, the same or different, both matching goods this harvester produced there. Several harvesters visiting the same settlement each collect the bonus, if they each take a hex there.
- Example: a 2+2 visiting two cities makes 2 + 2 + 4 = 8 goods.

## 8. Harvesters and phases

A harvester's number is X+Y, the same on both faces, and buying the first one of a number starts the phase of that number.

| Phase | Harvester | Price | Copies | Color | Limit | ORs per set | When the phase starts |
|---|---|---|---|---|---|---|---|
| 1 | 1 | $40 | 8 | Yellow | 4 | 1 | |
| 2 | 2 / 1+1 | $80 | 4 | Yellow | 4 | 1 | |
| 3 | 2+1 | $120 | 4 | Green | 4 | 2 | towns; homes in open slots or by upgrade; 1s rust |
| 4 | 3+1 / 2+2 | $200 | 2 | Green | 3 | 2 | 2s rust |
| 5 | 3+2 / 2+3 | $350 | 3 | Brown | 2 | 3 | cities; privates stop paying |
| 6 | 4+2 / 3+3 | $500 | 2 | Brown | 2 | 3 | 3s rust |
| 8 | 4+4 | $800 | unlimited | Brown | 2 | 3 | 4s rust |

- There is no phase 7. 5s, 6s and 8s never rust.
- Two-sided cards: choose the side when you buy.
- Harvesters are bought in order. A company may buy a harvester from another company at any agreed price of at least $1. Only the operating company buys, and only in step 6, after its dividend.

## 9. Forced purchase and closing

A company with no harvester in step 6 must buy one, whether or not it has anywhere to use it. (Nothing in this game could force a company out of owning none, so it isn't allowed.)

1. Spend the treasury. Sell all goods the company holds, to the market only.
2. If still short, the president pays the rest, first from cash, then by selling shares: only as many as cover the purchase, or all the president can sell if even that is not enough. These are the only shares that change hands in an operating round. **The company's own shares may not be sold for this.**
3. If still short, the company closes. The president keeps all their own cash.

A company closes in two ways: it can't buy a harvester it must have (above), or its share price token enters **B** on the stock market. ("Fails" and "goes bankrupt" mean the same.) Doing nothing in a turn is allowed.

**Closing a company:** its markers come off the board, reopening their slots. Its harvesters, goods and cash are discarded to the supply, so none of them can be bought. Its certificates are returned to the IPO, worthless, and its charter to the unstarted charters: anyone may start it again later. Roads and settlements stay.

## 10. Privates

Auctioned before the first stock round, one at a time, in order. A player chosen at random has the first bid on the first private, the player to their left the first bid on the second, and so on round the table. The first bid is at least the private's price, and each raise at least $5 more than the bid before. Bidding goes round the table; a player who passes is out of this private, and the last one left gets it for their bid. If everyone passes before anyone has bid, it gets $5 cheaper and is offered again in the same order; at $0 the player who has the first bid on it takes it. After the last one, players change seats so that, going to the left, they sit in order of cash, least first (as in 1880: whoever spent most in the auction goes first); players with the same cash keep the order they sat in, counting from the first bidder on the first private. The player with the least cash has priority in the first stock round. Privates cannot be traded or sold between players.

| # | Private | Price | Pays | Phase | Close it in the turn of a company you control (a build private: in its build step) |
|---|---|---|---|---|---|
| 0 | Windfall | $15 | $5 | any phase | Move 1 good from the market stock to that company, or to another company with a marker on the board if its president agrees. |
| 1 | Importer | $30 | $10 | from green | Give that company, or another company with a marker on the board if its president agrees, any 2 goods from the supply. |
| 2 | Unexpected Demand | $30 | $10 | from green | Remove up to 10 goods of your choice from the market stock and return them to the supply. |
| 3 | Highway Team | $45 | $15 | any phase | Lay up to 2 roads connected to your network at no cost, one after the other. The company still makes its build action. |
| 4 | Settlers | $60 | $20 | any phase | Build a village within your network at no cost. This counts as the company's build action. This may be the company's initial village. |
| 5 | Migration | $75 | $25 | from green | Upgrade a village within your network to a town at no cost. This counts as the company's build action. |
| 6 | Population Explosion | $90 | $30 | from brown | Upgrade a town within your network to a city at no cost. This counts as the company's build action. |

- Each pays its owner at the start of each operating round, until phase 5 starts. From then on none pays, but each still counts toward the certificate limit until it is closed, and those whose time hasn't passed can still be used. Green or later: from phase 3. Brown: from phase 5.
- **Companies can't own or buy privates.** A player keeps a private and closes it for its ability, once.
- It is used in a company's operating turn. You control the companies you are president of. The company's president uses their own privates only. Windfall and Importer may also be used by their owner, in the turn of a company they run, for any other company with a marker on the board, if its president agrees.
- Goods and building rules apply as usual. Highway Team lays up to 2 roads. It needs the company's home, and is used in the build step, before or after the company's build, which it does not use: the roads are placed one after the other, so the second may extend the first. The free village, town or city places a marker as usual, and the piece must be in the supply. Goods removed by Unexpected Demand leave for nothing.
- Windfall, Importer and Unexpected Demand can be used at any point of the turn.

## 11. Market prices

Companies **receive** 10 / 15 / 20 / 25 / 30 / 35 / 40 and **pay** 13 / 20 / 26 / 33 / 40 / 46 / 52. **Import** $60 each, unlimited, when the market has none of that good. Goods start with **9 brick**, **5 lumber**, **7 each of bread and iron** and **no gold** in stock, priced by rarity: **brick $15, lumber and bread $20, iron and gold $25** (what companies receive). Gold starts with no stock, so its price climbs from the first OR.

## 12. End of game

The game ends when the island is **fully colonized**: when all **6 towns and 3 cities** are on it at once. Finish the set of operating rounds in progress, then play **one more stock round and one full set of 3 operating rounds**, and the game is over. Once set off this can't be undone.

As a backstop, if the $12,000 bank breaks first, finish the current set of operating rounds (if it breaks in a stock round, play the whole set that follows) and the game is over. The bank goes on paying in full: bring out more chips. If both happen, whichever ends sooner counts. Reaching the top of the stock market does not end the game.

## 13. Variant: the bandit (optional)

Used only when the players agree to it before the game. The bandit is a piece that stands on one hex, or off the island, where it starts. Once on the island it stays on it.

- In every stock round but the first, on your turn, after you sell or buy, or instead of passing, you may bribe the bandit, or raise your bribe, to any higher total. The bribe is the last action of your turn, and it is an action, not a pass. The money is set aside and can't be spent meanwhile.
- At the end of the stock round the highest bribe is paid to the bank, and every other bribe goes back to its player. On a tie, whoever reached that amount first wins. The winner moves the bandit to any hex, or leaves it where it is.
- Wherever the bandit ends, moved or left, if any company with a marker in a settlement touching that hex holds goods, the winner takes one good of their choice from one of those companies and gives it to any floated company they choose: their own, or anyone's but the company robbed. If none of them holds goods, nothing is taken.
- **The hex under the bandit produces nothing**, for every company. A town's or city's bonus good must still be one produced there, so it can't be that hex's good unless another hex there gives it.
- A bribe is an action: priority goes to the player after the last to buy, sell or bribe.

## 14. Variant: resource variance (optional)

Used only when the players agree to it before the game. It makes some islands short of a good, so where you build and what you trade for matter more.

- Use all 24 hexes: 6 brick, 5 lumber, 5 bread, 4 iron and 4 gold.
- Put them all in the bag, draw 19 to build the island, and set the other 5 aside unseen.
- If any good has no hex on the island, deal again.
- Everything else is unchanged.
