# 18Colonizers

This document describes the inital core ideas of 18Colonizers. It is merely a working document, and not to be part of the final product. This project is inspired by 18CTN, but that game bolted buying/selling onto a stock Settlers of Catan game and it missed the core features of an 18xx. 

This seeks to keep the idea of the Catan island, with resource production, roads, cities, and towns, but it eliminates the randomness. It introduces an obselescence mechanism to ensure that president liability is a thing.

## Summary

### Ideas kept from Catan:
* An island made up of hexes. Initially in the same shape, with the hexes randomized and surrounded by water.
* Roads, towns, and cities, with their costs similar to or the same as Catan.
* A production phase.

### Adjustments to the Catan idea
* A Stock round followed by one or more operating rounds.
* Each "player" is now a company, with shares. The player with the most shares is the president of the company and operates it.
* Introduce a "resource market". This is a market where resources and be bought and sold. The price of resources will change at the start of the operating round based upon supply and demand. If there are no resources available on the resource market, resources can always be imported for the maximum price.
* Instead of rolling dice for production, companies will own machines that will harvest resources.
* Building roads, towns, and cities will require resources; these can either be purchased or bought on the resource market.
* Beginning of OR:
  * Adjust market. First, export some amount of goods. Then, adjust the price UP if the number of goods are under the low supply threshold or the price DOWN if the number of goods ar under the high supply threshold.
* Operating round:
  * Buy/Sell from resource market.
  * Build.
    * A player may build 1 road and build 1 town or upgrade 1 town into 1 city.
    * During green phase, a company may have 1 town upgraded to city.
    * During brown phase this is not limited.
  * Produce. 
    * Harvesters are numbered as X+Y. Each harvester chooses X linked towns/cities -- a contiguous route must be able to be drawn between each town. Each town produces Y resources, each one must be from a different hex that the town is touching. Thus, a 1+3 would pick one town/city, and produce 1 resource from each hex it is touching. If a town/city is only touching 2 hexes, the excess is lost. A city then produces 1 bonus resource matching 1 produced.
    * When multiple harvesters run, they cannot produce from a hex that has already produced, but they *can* use towns/cities that have produced, but they must use different hexes.
  * Pay dividend; in order to pay a dividend, any, all, or none of the produced goods can be sold to the resource market. The proceeds are then paid out as a dividend.
  * Purchase harvester (name must be considered but replaces trains)
    * Companies are required to own harvesters, and must buy one if they do not have one. They must emergency sell resources. 
  * Check for bankruptcy
    * Companies are bankrupt if they do not own a harvester OR are in the bankrupt section of the stock market. Note: Potentially companies should bankrupt if they neither produce NOR build since part of the idea is companies should be actively colonizing the island.
* Stock round
  1. Sell shares
  2. Buy 1 share or par company
  3. Maybe rule: Bribe the robber or increase your bribe.
    * If we do this the robber is probably handled at the end of the SR: The player who paid the highest bribe moves the robber. Hexes with the robber cannot produce. 

## Systems
### Companies
* Companies have 10 shares, with the President's certificate being a 20% share.
* Charters contain the houses/cities.
* Par values go from $60-$100 in $10 increments.
* 8 companies?
* Should city/town pieces have stickers or with 8 companies can we rely purely on color to distinguish?

#### Company powers (under consideration, not decided; December 2026)
To make the companies less bland, each could have one small power. None too strong, and none clearly the best;
early and late companies may differ. Each bends one rule at one step of the turn, none compounds (no extra goods
every OR), and none copies a private.

| Company | Power | When it pays |
|---|---|---|
| Ravensport Charter | Its home does not count as its build: it builds its home and builds again in its first OR. | Early, once; worth fighting over in the first SR |
| Harvest Home Society | It may keep 2 more goods than the storage limit (5 in yellow). | Early: enough to corner a good |
| Fernhollow Colony | A road build lays up to 3 roads instead of 2. | Early to mid: two road builds are worth three |
| Tidewater Company | Once per OR, in trading, it may import 1 good for $40 (imports are $60). | Mid; open: whether it may while the market still has that good |
| Amber Shoals Company | A town or city bonus at a coastal settlement may be Bread, whatever was worked there. | Mid |
| Stargazer Venture | One phase early: it may build towns from phase 2 and cities from phase 4. | Mid: the race for town and city spots |
| Cinder Cape Company | Once per build, 1 Iron may stand in for 1 of any other good. | Later, and flexible: cities need iron, and any missing good can be covered |
| Lantern Point Company | Settlements with no open slot do not block its connections. | Late: a crowded island |

Considered and dropped: half-pay (Stargazer), buying a good from another company without consent (Ravensport), one
harvester over the limit, one road per build costing only Lumber. Next, if pursued: try each power alone in bot
games to catch one clearly too strong or too weak, then human playtests.

#### Market privates (under consideration, not decided; December 2026)
A replacement for the current privates, focused on the resource market, the thing this game does that no other does.
Every one makes selling better or moves prices; none makes buying cheaper. None pays income.

- **Ten privates; deal players + 1 at random each game** and auction those. Bidding starts at $0 and the table sets
  the price; a private everyone passes on is discarded. After the auction, players reseat **most cash first** (the
  reverse of the 1880 rule now in the rulebook).
- **Ports, one for each good (5):** buy that good for $30, up to 2 a round, in the trade step only: goods must be
  stored first, and the money goes to the treasury, never the dividend. Like a Catan 2:1 harbor: plentiful goods into
  building money. The owner's companies use it; other companies by agreement.
- **General port:** buys any good for $20, up to 3 a round, in the trade step only. The 3:1 harbor.
- **Warehouse:** 3 storage spaces shared by the owner's companies; goods move between those companies in the trade
  step, with no money.
- **Exchange:** at the price change, the owner may count one good's stock as 1 more or 1 less (one good a round).
- **Customs House:** once a round, name one good: its exports are doubled, or stopped.
- **Export Agent:** at every export step, exports 1 cube of a good the owner chooses, whatever its price.

Why: in play the building privates went unused until brown, since closing them early gave up too much income; and the
market is where this game is distinctive. Dropped from consideration: a broker that buys at the sell price (makes
buying cheaper), a direct price move (too strong). Next: test in the engine on a branch, then playtests.

### Harvesters
* Yellow phase
  * 1
  * 2 / 1+1 (double sided)
* Green phase
  * 2 -- rusts 1
  * 2+1 / 3 -- rusts 2 / 1+1
* Brown phase
  * 2+2 / 3+1 -- rusts 2
  * 4+1 / 3+2 -- rusts 2+1 / 3
  * 4+2

### Resource market
The resource market is a board, with 1 track for each resource, and a pool to place resource tokens. Each line on the track has a buy/sell price.

### Stock market
Should we use a simple 2d market here or go with a more complex 3d market?

## Components
### Hexes
Note: For copyright reasons we might want to use not exactly the same resources as Catan.
* Wheat
* Sheep
* Brick
* Wood
* Stone
* Open Sea
* Sea with Port (Ports are starting locations)

### Board pieces
* Roads
* Towns
* Cities
* Resources

### Cards
* Charters for each company
* Stock certificates for each company
* Harvesters
* Private companies

### Boards
* The stock market
* The resource market

## Unknowns
* In Catan, roads are owned by players and a player can only use their own roads for building. In 18xx, however, track is shared and station tokens are what matter. Which direction should this game go? Lean: Roads are generic.
* In 18CTn the robber is kept as a special company that operates by moving the robber around and stealing resources from companies. I'm not sure if this should be kept, as it isn't particularly fitting with an 18xx. That said, a robber token that steals the production from a hex could be an interesting way of doing attacks, but having it as a company would limit it to a single player. Maybe it's an SR action, where you could bribe the robber to move? Worth considering.
* Balancing costs will be required. In 18xx, the primary costs are first trains and secondarily stations and terrain costs. This game will require spending resources in order to build towns and cities.
* Should a company's assets be auctioned off when it is bankrupted or simply removed? Since the assets are just towns and cities I think a simple auction seems like a good idea (and a player might do this on purpose to try and get resources from a failing company into a good one at the cost of having to compete with other companies for it)
* Catan has just towns and cities. Should we have 3 levels? village, town, city? If we do villages, then towns would produce 1 bonus resource and cities would produce 2 bonus resources.
* Should this be full cap or partial cap? Partial cap has more potential for infusing cash into companies as they go.
* Resource market: We need to balance the cost of goods, the starting goods available, the number to remove during export, and the top/bottom thresholds of the market.