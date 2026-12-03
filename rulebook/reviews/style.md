# Style review of rulebook.md

Standard: STYLE.md. Quotes drop the `{.term}` markup for readability. Rule numbers are the rulebook's. "Cut" means delete the sentence; the rule survives elsewhere.

Banned-word scan first: none of the listed AI words (delve, crucial, key, ensure, enhance, robust, and the rest) or banned phrases ("note that", "simply", "just", "of course", "in other words") appear. No contractions, Latin abbreviations, "&", em dashes, or "should". The AI-language problems are of the other kind: restating, reassurance, explaining why, filler ("as usual", "still", "and so on"), rhythm triplets, and one hedge.

## 1. AI language

### 1a. Restating (a sentence that says the previous one again)

| Rule | Current | Problem | Proposed |
|---|---|---|---|
| 2.4.9 | "Prices change only at the end of an OR (section 8.5). They do not change when goods are bought, sold or imported." | 2nd sentence restates "only" | "Prices change only at the end of an OR (section 8.5)." |
| 3.1.1 | "The game passes through phases 1, 2, 3, 4, 5, 6 and 8. There is no phase 7." | 2nd sentence restates the list | "The phases are 1–6 and 8; there is no phase 7." (keep only if the designer wants the reminder) |
| 3.2.6 | "The bank sells its harvesters in order, phase 1 first. A harvester is on sale only when every harvester of a lower phase has been sold." | 2nd sentence restates the 1st | "A harvester is on sale from the bank only when every harvester of a lower phase has been sold." |
| 5.2.11 | "...takes the priority marker. That player has priority in the first SR." | restates | "...takes the priority marker for the first SR." |
| 5.4.1 | "move 1 good from the market stock to the operating company. The good must be in the market stock." | restates | Cut 2nd sentence. |
| 6.6.5 | "Starting a company counts as the player's purchase for the turn." | restates 6.1.2 and 6.1.3 | Cut. |
| 7.5.4 | "Only a move left can enter a B space. A sale never moves a token into B." | 2nd sentence follows from the 1st | "Only a move left enters a B space." |
| 8.4.3 | "A company may do nothing in its turn except pay $0 in step 5. Its share price token then moves left 1." | restates 8.4.2, 12.2.9, 12.3.1 | Cut. |
| 9.3.5 | "Only the operating company may make a deal, and only in step 1. Players never take part in a deal with their own cash." | 1st sentence restates 9.3.1 | "Players may not add their own cash to a deal." |
| 10.1.4 | "A company may make 1 build action in each OR." | restates 10.1.1 | Cut. |
| 10.2.4 | "A settlement with an open slot does not block, whoever has markers there." | restates the definition in 10.2.2 | Cut. |
| 10.3.4 | "A company with no home may not build roads." | restates 10.1.5 | Cut. |
| 10.7.5 | "A company pays the normal cost for its home." | restates "for its fee", "for its goods" in 10.7.3 | Cut. |
| 10.7.6, 10.7.7 | "Until a company has a marker on the island, other companies may not make deals with it." / "In step 1 before its home is built, a company may make deals only with companies that have a marker on the island." | both restate 9.3.7 | Cut both; 9.3.7 covers them. |
| 12.2.1 | "...pays all its proceeds or withholds all of them. It may not pay a part." | restates | Cut 2nd sentence. |
| 13.1.7 | "Only the operating company may buy a harvester, and only in step 6." | restates 9.3.9 and 13.1.1 | Cut. |
| 13.1.8 | "A company may sell its last harvester to another company. It then has no harvester." | 2nd sentence is obvious | Cut 2nd sentence. |
| 13.2.7 | "The president chooses the face of a 2-faced harvester in a forced purchase, as usual." | restates 3.2.5 | Cut. |
| 4.5.3 | "Roads and settlements stay on the island when a company closes." | restates 2.3.9 | Cut. |
| 4.5.4 | "Any player may start a closed company again later, as an unstarted company." | restates 4.5.2 item 7 | Cut, or keep this and cut item 7: "A closed company may be started again (section 6.6)." |
| 11.3 example 1 | "...2 extra goods, and 4 bonus goods. That is 2 + 2 + 4 = 8 goods." | restating sum | "A 2+2 harvester that visits 2 cities takes 2 goods for the visits, 2 extra goods, and 4 bonus goods: 8 in all." |

### 1b. Rules repeated across chapters

STYLE: "Cut what is ... repeated elsewhere." Each pair below states one rule twice; keep one and point to it.

| Rules | Duplicate | Keep |
|---|---|---|
| 1.3.1 / 6.1.1 | "Turns pass to the left." | 1.3.1; cut from 6.1.1 |
| 2.4.8 / 9.2.2 | import at $60 | 9.2.2; make 2.4.8 the definition only: "Buying a good the market stock has none of is an import (rule 9.2.2)." |
| 2.4.9 / 9.2.6 | prices fixed during trading | 2.4.9; cut 9.2.6 |
| 2.5.3 / 14.2.1 | bank breaks at $0 | 2.5.3; cut 14.2.1 |
| 3.3.3, 3.3.4 / 5.1.5, 10.5, 10.7.3 | what changes at phases 3 and 5 | cut 3.3.3 and 3.3.4, or make them one `::: note` |
| 3.1.5 / 8.1.1 / 13.3.1 | ORs per set and storage limit | 3.1.5 table; 8.1.1 and 13.3.1 refer to it |
| 4.3.2 / 6.6.1 | list of par prices | 6.6.1; 4.3.2 says "chosen when it starts (rule 6.6.1)" |
| 5.1.6 / 6.2.1 | private counts 1 certificate | 6.2.1; cut 5.1.6 |
| 7.3.1 / 12.3.1 | dividend moves table | 12.3.1; 7.3.1 keeps one row "Pays out: see rule 12.3.1" |
| 10.1.1 / 10.6.2 | open slot fees | 10.1.1 table; 10.6.2 "The fee is in rule 10.1.1." |
| 5.4.5 / 10.3.3 | "The second road may extend the first." | 10.3.3; cut from 5.4.5 |

### 1c. Reassurance and explaining why

| Rule | Current | Problem | Proposed |
|---|---|---|---|
| 2.1 note | "Playtests have never needed more than 7 villages or 24 roads." | reassures; not a rule or reminder | Cut. |
| 2.2.9 | "The island has no ports." | reassures Catan players | Cut, or move to a note. |
| 6.6.6 | "A player may start a company in any SR, including the first." | reassures; nothing forbids it | Cut. |
| 8.3.5 | "The next company is chosen each time a turn ends, so a share price that changes during the OR changes the order." | explains the consequence | "The next company is chosen each time a turn ends, by the share prices at that time." |
| 8.3.6 | "The back shows that it has operated in this OR." | explains the purpose | Cut. |
| 11.2.8 | "What other companies harvest does not matter." | reassures; 11.2.6 already says "per company" | Cut. |
| 14.1.4 | "Reaching the top of the stock market does not end the game." | reassures 18xx players | Cut, or move to a note. |
| 15.2.5 | "Every other rule is unchanged." | padding | Cut. |
| 13.2.1 | "whether or not it has anywhere to use it" | anticipates an objection | Cut the clause. |

### 1d. Filler words and hedging

| Rule | Current | Problem | Proposed |
|---|---|---|---|
| 2.1.2 | "Poker chips worth about $12,000 in all serve" | hedge; 2.5.1 says exactly $12,000 | "Use $12,000 in poker chips, including $1 chips." |
| 3.4.2 | "This holds even for a harvester whose purchase would rust some of its own." | throat-clearing "This holds even" | "A company at its limit may not buy a harvester, even one whose purchase would rust some of its own." |
| 5.2.2 | "and so on round the table, one player further for each private" | filler "and so on" | "The first bid on each later private goes to the next player to the left." |
| 5.3.7 | "apply to a private's ability as usual" | filler "as usual" | "A private's ability follows the goods and building rules, except for the cost it waives." |
| 5.4.11 | "the company places a marker as usual" | "as usual" hides that the marker is optional on an upgrade (10.5.6) | "...the piece must be in the supply. Markers are placed as in sections 10.4 and 10.5." |
| 13.2.3 item 3 | "under the usual rules of section 6.3" | filler | "following section 6.3" |
| 15.1.13 | "must still match" | filler "still" | "must match" |
| 3.1.6 | "The phase color also decides" | filler "also" | "The phase color decides" |

### 1e. Rhythm triplets and colons for effect

| Rule | Current | Problem | Proposed |
|---|---|---|---|
| 9.3.2 | "goods for money, money for goods, or goods for goods, with or without money" | rhythm triplet; first 2 are the same trade | "A deal exchanges goods for money, or goods for goods with or without money." |
| 12.1.1 | "may sell any, all or none of its harvested goods" | rhythm triplet | "may sell any number of its harvested goods." |
| 11.3 example 2 | "FH harvests 1 Lumber, 4 Meat and 3 Iron: 8 goods." | colon for a punch line (and the sum is wrong, see section 8) | "FH harvests 7 goods: 1 Lumber, 3 Meat, and 3 Iron." |

## 2. Vocabulary and term marks

| Rule | Current | Problem | Proposed |
|---|---|---|---|
| 3.3.2, 3.4.3, 3.4.4, 3.4.5 | "discards down to the limit"; "which harvesters to discard"; "A discarded harvester" | STYLE: "discard" is only for cards from a hand | 3.3.2(2) "Each company over its new harvester limit removes harvesters down to the limit (section 3.4)." 3.4.3 "...it removes harvesters down to the limit at once." 3.4.4 "...chooses which harvesters to remove." 3.4.5 "A removed harvester leaves the game." |
| 15.2.3, 15.2.4 | "deal 19 to build the island"; "shuffle all 24 and deal again" | [deal] is the company-trade term, here marked for dealing hexes | 15.2.3 "Shuffle them face down. Place 19 face up to build the island, and set the other 5 aside unseen." 15.2.4 "...shuffle all 24 and place them again." No term mark. |
| 7.4.4, figure 7.4 | "Each step of a move is checked by itself. If a step would enter..."; "The first step right" | "step" is only a part of a company's turn | "Each 1-space move is checked by itself. If a 1-space move would enter..."; "The first move right" |
| 2.6.1, 6.1.2, 13.2.3 | "Setup takes these steps:"; "a player takes these steps in order:"; "these steps follow:" | "step" outside the company turn | "Set up in this order:"; "a player does these in order:"; "these happen in order:" (as in 3.3.2 and 8.5.1) |
| 2.4.6, 8.5.4 | "Each good has 1 price marker on its track. The price marker shows..."; "each good's price marker moves" | "marker" is only the company's marker; 2.6.1 and figures say "cube" | "Each good has a [price cube]{.term} on its track. It shows 2 prices for that good:"; "each good's price cube moves". Add to glossary. |
| 2.1.1, 8.1.3, 5.2.11 | "Round marker", "Priority marker" | "marker" overloaded | Consider other names (for example "round pawn", "priority card"); the choice of name is arbitrary. Low priority. |
| 8.3.6, 8.5.1 | "turns its share price token to its back"; "Turn every share price token to its front" | STYLE uses "flip" | "flips its share price token"; "Flip every share price token to its front" |
| 5.4.4 | "return up to 10 goods ... from the market stock to the supply" | "return" means goods to the market | "move up to 10 goods, of any kinds, from the market stock to the supply" |
| 5.4.5 / 10.3.1 / 10.3.4 | "lays 2 roads"; "places 1 or 2 roads"; "may not build roads" | 3 verbs for 1 act | "builds" throughout: 5.4.5 "the operating company builds 2 roads at no cost" |
| 6.3.7, 6.4.5 | "shares that include the presidency"; "sells the presidency" | "presidency" undefined | 6.3.7 "A president may sell shares so that another player becomes president only if that player holds at least 2 shares of the company." 6.4.5 "If the old president's sale makes another player president, the exchange in rule 6.4.4 happens first..." |
| 7.3.1, 7.3.2 | "Sold out at the end of an SR"; "sold out is in rule 6.7.2" | "sold out" undefined | "No shares in IPO or Bank pool at the end of an SR" |
| 7.5.4 | "into B" | short form of "B space" | "into a B space" |
| 7.3.1 / 12.3.1 | "Pays or withholds $0", "no move", "twice the share price" / "$0", "none", "2× the share price" | 2 tables, 2 wordings | Use 12.3.1's wording ("Total paid out", "none", "2×") in both, or keep one table (section 1b). |
| 15.1.5 | "A bribe is an action." | "action" undefined | "For priority, a bribe counts as a purchase: priority goes to the player to the left of the last player to buy, sell, or bribe." |
| 2.3.4 / 2.4.5 | "A town or city that is not on the island is in the supply." / "The goods in no company's hands and not in the market stock are the supply." | [supply] defined twice, with 2 scopes; glossary has goods only | One definition at 2.4.5: "Goods and pieces not on the island, not held by a company, and not in the market stock are the [supply]{.term}." Glossary to match. |
| 5.3.3 onward | "operating company" | used 15+ times, never defined or marked | Add 8.2.3: "The company taking its turn is the [operating company]{.term}." Add to glossary. |
| 2.2.8, 11.2.4–11.2.7 | "works each hex"; "worked" | key verb, not marked or in glossary | Mark [work]{.term} in 2.2.8; glossary "Work: a settlement taking a good from a hex it touches (2.2.8)". |
| 2.3.1 | "Village, town and city are the 3 kinds of settlement." | "Village" unmarked where defined; town and city marked | "[Village]{.term}, [town]{.term}, and [city]{.term} are the 3 kinds of settlement." |
| 2.3.4, 7.4.2, 14.1.1 | "3 cities", "the towns or cities", "all 3 cities" | plural "cities" never marked, "towns" is | Mark consistently or accept that only singulars are marked. |
| 5.4.1–5.4.10 | [Windfall], [Importer], ... marked | marked terms missing from glossary | Add the 7 privates to the glossary, or unmark them. |
| 3.1.6 | "the export rates of the market" | 8.5.2 says "budget" and "ceiling" | "and the market's export budget and ceiling (section 8.5)" |
| 5.1.2 table | column "Phase" | collides with "Phase" in 3.2.4 table | Column "Usable" |
| 4.3 example | "starts TW at par $80" | "par price" is the term | "starts TW at a par price of $80" |
| Glossary | "Close: a company or private leaves play" | "leaves play" not used; a company does not leave the game | "Close: a company returning to unstarted, or a private leaving the game (4.5.2, 5.1.7)" |
| Glossary | "Marker: a company's 10 mm disc on the island" | "disc" is the par disc's word; "10 mm" extraneous | "Marker: a company's piece in a settlement slot (2.3.6)" |
| Glossary | "Bandit ... (15.1.1)"; "Certificate limit ... (6.2.1)" | point to rules that do not define them | 15.1.2; 2.6.3 |
| Glossary | "Bank pool: the area of the shares board for shares sold by players" | differs from 4.1.3 "lower part of the shares board" | "the lower part of the shares board (4.1.3)" |
| Glossary | "B space" sorted after "Bank pool" | alphabetical order | Place before "Bandit", or sort as "B space" consistently |
| OR and SR, chapters 2, 3, 5, 7, 10, 11, 13, 14, 15 | first use "an OR", "the first SR" without spelling out | STYLE: spell out at first use in each section | First use per chapter: "Operating Round (OR)", "Stock Round (SR)". Example 2.4.9: "at the end of an Operating Round (OR)". |
| 5.3.6 vs elsewhere | "step 2 · Build" vs "step 2" | 2 forms for step references | "step 2 · Build" at first mention in each section, "step 2" after; or always the short form |

## 3. Conditions before effects; modal and trigger words

### 3a. Condition after the effect

| Rule | Current | Proposed |
|---|---|---|
| 5.3.3 | "The president of the operating company may use another player's private for that company, if its owner agrees." | "If its owner agrees, the president of the operating company may use another player's private for that company." |
| 5.4.3 | "When its owner uses Windfall or Importer in the turn of a company they are president of, they may instead give the goods to another company with a marker on the island, if that company's president agrees." | "If an owner uses Windfall or Importer in the turn of a company they are president of, and the president of another company with a marker on the island agrees, they may give the goods to that company instead." |
| 6.2.3 | "A player may not buy a share, or start a company, if it would put them over the certificate limit." | "If buying a share or starting a company would put a player over the certificate limit, they may not do it." |
| 6.2.4 | "A player may not hold more than 6 shares (60%) of a company, unless its share price token is in the yellow zone." | "Unless a company's share price token is in the yellow zone, a player may not hold more than 6 shares (60%) of it." |
| 6.2.6 | "On their turn, a player over the certificate limit must sell down to it before buying or passing, if any sale is allowed. This does not apply in the first SR." | "After the first SR, if a player is over the certificate limit on their turn and a sale is allowed, they must sell down to the limit before buying or passing." |
| 6.3.5 | "A player may not sell shares if the Bank pool would then hold more than 5 shares of that company." | "If the Bank pool would then hold more than 5 shares of a company, a player may not sell shares of it." |
| 8.4.2 | "A company may skip steps 1, 2, 3, 4 and 6, except that a company with no home must build it (section 10.7), and a company with no harvester must buy one in step 6 (section 13.2)." | Split; see section 7. |
| 11.3.4 | "Several harvesters that visit the same settlement each collect its bonus, if each takes a hex there." | "If several harvesters visit the same settlement and each takes a good from a hex there, each collects its bonus." |
| 13.1.6 | "The company may buy a harvester from another company with a marker on the island, if both presidents agree, at any price of at least $1, paid from its treasury to the other company's treasury." | "If both presidents agree, the company may buy a harvester from another company with a marker on the island. The price is at least $1, paid from treasury to treasury." (2 rules; see section 7) |

### 3b. "when" where "if" is meant (the event may not happen)

| Rule | Current | Proposed |
|---|---|---|
| 2.4.8, 9.2.2 | "When the market stock has none of a good" | "If the market stock has none of a good" |
| 2.5.3 | "When the bank holds $0 or less" | "If the bank holds $0 or less" |
| 4.5.2 | "When a company closes, these happen:" | "If a company closes, these happen in order:" |
| 6.4.5 | "When the old president sells the presidency" | "If the old president's sale makes another player president" |
| 14.1.2 | "When the island becomes fully colonized" | "If the island becomes fully colonized" |
| 3.3.3, 3.3.4 | "When phase 3 starts, towns may be built" | Describes a state, not a trigger: "From green, towns may be built" (if the rules are kept; see 1b) |
| 14.1.3 | "Once the island is fully colonized" | "After the island is fully colonized" |
| Glossary | "Float: a company receives 10× par once 60% has left its IPO" | "Float: a company receiving 10× par when 60% has left its IPO" |

### 3c. may / may not / cannot / must

| Rule | Current | Problem | Proposed |
|---|---|---|---|
| 7.5.4 | "Only a move left can enter a B space." | "can" | "Only a move left enters a B space." |
| 9.3.5 | "Players never take part in a deal with their own cash." | "never" where "may not" forbids | "Players may not add their own cash to a deal." |
| 10.1.5 | "may make no build action but its home" | awkward negation | "A company with no home may build only its home (section 10.7)." |
| 10.7.2 | "a company's build action must place its home. It may do nothing after step 1 until it has." | "must" and "may do nothing" contradict 10.7.9, which lets it continue without a home | "If it can, a company builds its home in its first OR (rule 10.7.9)." Rules reviewer to confirm. |
| 15.1.3 | "In each SR but the first" | "but" for "except" | "In each SR except the first" |

### 3d. each / every / all

| Rule | Current | Proposed |
|---|---|---|
| 3.3.2 item 2 | "Every company over its new harvester limit" | "Each company over its new harvester limit" (one by one) |
| 15.1.6 | "Every other bribe goes back to its player." | "Each other bribe goes back to its player." |

## 4. Numbers, symbols, punctuation, spelling

### 4a. Serial comma (STYLE: "Serial comma in lists of three or more")

The rulebook omits the serial comma almost everywhere; it has it only in 1.1.3, 3.1.3, 9.3.2, and the first 11.3 example. Note that STYLE.md's own vocabulary table also omits it ("Village, town and city"); fix both. Add the comma in:

- Heading 2.3 "Settlements, roads and markers" → "Settlements, roads, and markers"
- 2.2.1 "rows of 3, 4, 5, 4 and 3" (and 2.6.1 step 1)
- 2.2.2 "Brick, Lumber, Meat, Bread or Iron"
- 2.2.3 "3 Brick, 4 Lumber, 5 Meat, 4 Bread and 3 Iron hexes"
- 2.3.2 "a village has 1, a town 2 and a city 3"
- 2.4.1 "Brick, Lumber, Meat, Bread and Iron"
- 2.4.9 "bought, sold or imported" (if kept)
- 2.6.1 step 2 "the stock market, the shares board and the resource market"; step 5 "its charter, 4 markers and share price token"; step 8 "the villages, towns, cities and roads"
- 3.1.1 "1, 2, 3, 4, 5, 6 and 8"; 3.1.3 "phases 5, 6 and 8"
- 4.3.2, 6.6.1 "$65, $70, $75, $80, $90 or $100"
- 4.4.1 "treasury, goods and harvesters"
- 5.1.1 "a price, an income and an ability"
- 5.3.5 "Windfall, Importer and Unexpected Demand"; 5.3.6 "Highway Team, Settlers, Migration and Population Explosion"; 5.4.11 "Settlers, Migration and Population Explosion"
- 8.4.2 "steps 1, 2, 3, 4 and 6"
- 10.1.1 table "1 Meat, 1 Bread and 1 Iron"; "1 Brick, 1 Lumber, 1 Meat and 1 Bread"; "2 Meat, 1 Bread and 2 Iron"; "$40 in a village, $100 in a town, $200 in a city" (no conjunction at all → "..., and $200 in a city")
- 10.6.2 "$40 in a village, $100 in a town and $200 in a city"
- 10.7.8 "a deal, purchase or sale"
- 12.1.1 "any, all or none" (if kept)
- 13.3.1 "3 goods in yellow, 5 in green and 7 in brown"
- 14.3.2 "Company treasuries, goods, harvesters and privates"
- 15.1.3 "buy, sell or pass"; 15.1.5 "buy, sell or bribe"
- 15.2.2 "4 Brick, 5 Lumber, 6 Meat, 5 Bread and 4 Iron"
- 11.3 example 2 "Lumber, Bread and Iron"; "1 Lumber, 4 Meat and 3 Iron"
- Glossary: Brown "5, 6 and 8"; Charter "treasury, goods and harvesters"; Goods; Private "price, income and ability"; Settlement "village, town or city"
- Figure briefs 1.1, 2.2, 2.3, 4.4, 6.3, 11.3 (same fix)

### 4b. Other numbers and symbols

| Rule | Current | Problem | Proposed |
|---|---|---|---|
| 7.3.1 | "Pays twice the share price or more" | multiples as "2×" | "Pays 2× the share price or more" |
| Figure 7.4 | "FH pays twice its price" | same | "FH pays 2× its share price" |
| 5.2 example | "4 players." | digit begins a sentence | "Four players." |
| 8.1.1 | "1, 2 or 3 Operating Rounds" | ranges with en dash elsewhere ("1–3" in 1.2.2, glossary) | "1–3 Operating Rounds (ORs)" |
| 5.2.10 | "takes it for free" | game value | "takes it for $0" |
| 11.2.2 | "All settlements one harvester visits" | count word | "All settlements a harvester visits" |
| Figures 1.1, 2.2 | "five colors"; "two coast corners"; "at one corner" | digits for counts | "5 colors"; "2 coast corners"; "at 1 corner" |

### 4c. US spelling and idiom

| Rule | Current | Proposed |
|---|---|---|
| 5.2.2 | "round the table" | "around the table" |
| 5.2.2 | "one player further" | "1 player farther" (or the rewrite in 1d) |
| 8.3.2, 8.3 example | "further right" | "farther right" (physical distance) |

## 5. Lists

| Rule | Current | Problem | Proposed |
|---|---|---|---|
| 4.5.1 | "- Its share price token enters a B space (rule 7.5.3)" / "- It cannot pay for a harvester it must buy (section 13.2)" | full sentences without periods | Add periods, or fragments: "- Its share price token entering a B space (rule 7.5.3)" / "- Failing to pay for a harvester it must buy (section 13.2)" |
| 6.2.1 | "- Each share certificate counts 1" (3 items) | sentences without periods | "Each share certificate counts 1." (periods on all 3) |
| 8.5.1 | "1. Turn every share price token to its front / 2. Exports (rule 8.5.2) / 3. Price changes (rule 8.5.4)" | imperative mixed with nouns | "1. Flip every share price token to its front. / 2. Export goods (rule 8.5.2). / 3. Change prices (rule 8.5.4)." |
| 6.1.2 vs 2.6.1 | imperatives without periods ("Sell any number of shares (section 6.3), or none") vs imperatives with periods (2.6.1) | 2 templates for the same form | Periods in 6.1.2, as in 2.6.1 |
| 8.4.1 | items 1–5 and 7 are "**Name**: description"; item 6 is "**Buy harvesters** (section 13.1)" | one item breaks the pattern | "6. **Buy harvesters**: buy harvesters from the bank or another company (section 13.1)" |
| 10.7.3 | item 1 ends "in any phase"; items 2–3 start "From green" | parallel items, different order | "- In any phase, a village on a coast corner, with no settlement at any adjacent corner" |
| 4.5.2 vs 3.3.2 | "these happen:" (numbered) vs "these happen in order:" | template drift | "these happen in order:" |
| Glossary | mixes noun phrases ("Bonus good: an extra good..."), clauses ("Bank breaks: the bank holds $0 or less"; "Close: a company or private leaves play"; "Float: a company receives..."), a verb phrase ("Bank: holds all money...") and gerunds ("Pay: paying the proceeds...") | one form per list | Noun phrases throughout: "Bank: the holder of all money not with players or companies"; "Bank breaks: the bank holding $0 or less"; "Float: a company receiving 10× par..." |

## 6. Headings

| Heading | Problem | Proposed |
|---|---|---|
| # Rulebook | the book's title is the game | "18Colonizers rulebook" (if the build does not add a title) |
| 2.3 Settlements, roads and markers | serial comma | Settlements, roads, and markers |
| 2.4 Goods and the resource market | article | Goods and resource market |
| 3.3 Start of a phase | article | Phase start |
| 4.5 Closing a company | article | Company closure |
| 5.1 Privates | repeats the chapter heading | Private list |
| 5.3 Using a private | article | Private use |
| 6.1 Turn | ambiguous with company turn | Player turn |
| 6.6 Starting a company | article; STYLE names "Start company" as the designer's exception | Start company |
| 6.7 End of the Stock Round | article | Stock Round end |
| 7.2 Moves / 7.3 Price moves | near-identical, hard to tell apart | Token moves / Move causes |
| 8.2 Start of an OR | article | OR start |
| 8.4 Company's turn | possessive where 6.1 uses none | Company turn |
| 8.5 End of an OR | article | OR end |
| 9.2 Trading with the market | article | Market trades |
| 12. Sell and dividends | verb beside a noun | Sales and dividends |
| 14.1 Fully colonized | adjective, not a noun phrase | Full colonization |
| 14.2 Bank breaks | clause, not a noun phrase | Broken bank |

## 7. One rule per number

### 7a. Numbers that hold two or more rules (split proposals for the main ones)

| Rule | Current | Proposed split |
|---|---|---|
| 1.3.2 | "A player's money is their cash. A company's money is its treasury." | 1.3.2 cash; 1.3.3 treasury |
| 1.3.4 | "Every amount is in whole dollars. 'Rounded down' means a fraction of a dollar is dropped." | 2 rules |
| 2.1.2 | "Money is not included. Poker chips..." | 2 rules, or make the chips a note |
| 2.3.1 | "...the 3 kinds of settlement. Settlements belong to no one." | 2.3.1 kinds; new rule "Settlements and roads belong to no one; every company uses every road." (merges 2.3.5's 2nd half) |
| 2.3.4 | "There are 6 towns and 3 cities. A town or city that is not on the island is in the supply." | count stays; supply moves to the single definition at 2.4.5 |
| 3.2.5 | "A card with 2 faces shows one on each side. When a company buys it, its president chooses the face. The face does not change afterward." | 3 rules; the 1st is a component description and can go |
| 3.4.2 | 2 sentences | 1 sentence (see 1d) |
| 5.2.5 | "The first bid ... is at least its price. Each later bid is at least $5 more..." | 2 rules |
| 5.4.6 | "Highway Team requires the company's home. It is used in step 2, before or after the build action, and the company still has its build action." | 5.4.6 "Highway Team requires the company's home." 5.4.7 "Highway Team is used in step 2, before or after the build action, and is not the build action." |
| 6.2.6 | 2 sentences | 1 sentence (see 3a) |
| 7.4.4 | "Each step of a move is checked by itself. If a step would enter..." | 2 rules |
| 8.4.2 | skip + home exception + harvester exception | 8.4.2 "A company may skip steps 1, 2, 3, 4, and 6." 8.4.3 "A company with no home may not skip building it (section 10.7)." 8.4.4 "A company with no harvester may not skip step 6 (section 13.2)." |
| 9.1.2 | "Trading ends when the company makes its build action. After the build, the company may not trade ... except to sell harvested goods in step 4." | 2nd sentence half-restates the 1st; keep: "Trading ends when the company makes its build action." and move the step 4 exception to 12.1.3 (already there) |
| 9.3.9 | harvesters only in step 6; goods after step 1 only in step 4 | 2 rules, both restating 13.1.6 and 12.1.3; cut |
| 13.1.6 | buy from company + price + payment | 2 rules (see 3a) |
| 13.2.3 item 3 | sells shares + then pays | split into items 3 and 4 |
| 14.1.2 | "...finish the OR set in progress. Then they play 1 more SR and 1 more OR set of 3 ORs. The game ends after that OR set." | 3 sentences, one sequence; render as a numbered list: "1. Finish the OR set in progress 2. Play 1 more SR 3. Play 1 more OR set of 3 ORs 4. The game ends" |
| 15.1.5 | "A bribe is an action. Priority goes to..." | 1 sentence (see section 2) |

Also two rules per number, lower priority: 2.1.3, 2.3.5, 2.4.2, 3.1.4, 3.2.7, 4.1.2, 4.1.3, 5.1.7, 5.2.2, 5.2.9, 5.4.4, 5.4.5, 5.4.7, 5.4.9, 5.4.10, 5.4.11, 6.1.1, 6.3.1, 6.3.7, 6.7.2, 6.7.4, 7.1.2, 7.1.3, 8.1.2, 8.5.2, 8.5.5, 8.5.6, 9.2.4, 9.3.6, 9.3.8, 10.1.2, 10.4.2, 10.5.4, 10.6.3, 10.6.5, 11.1.2, 11.2.5, 12.2.3, 13.2.1, 13.3.2, 13.3.4, 14.2.4, 15.1.2, 15.1.4, 15.1.13. Several are "rule + This is X" definitions (5.4.7, 5.4.9, 5.4.10, 13.2.1), which read fine and can stay if the designer accepts the template.

### 7b. Numbers that are not rules

| Rule | Current | Problem | Proposed |
|---|---|---|---|
| 4.2.4 | "A change of president is covered in section 6.4." | pointer, not a rule | Cut, or a `::: note` |
| 7.3.2 | "The dividend moves are covered in section 12.3. A sale is in section 6.3, and sold out is in rule 6.7.2." | pointers | Add a "Rule" column to the 7.3.1 table and cut 7.3.2 |

### 7c. Rules not numbered

None found in running text. Tables carry rules but hang off a numbered rule, which is fine. The 10.7 note states a rule; see section 8.

## 8. Examples and notes

| Place | Current | Problem | Proposed |
|---|---|---|---|
| 11.3 example 2 | "The city's bonus is 2 Iron; the town's bonus is 1 Meat. FH harvests 1 Lumber, 4 Meat and 3 Iron: 8 goods." | arithmetic: 2 visits + 2 extras + 3 bonus = 7; Meat is visit + extra + bonus = 3 | "FH harvests 7 goods: 1 Lumber, 3 Meat, and 3 Iron." Fix the figure brief ("the total: 8 goods") too. |
| 10.7 note | "If the treasury cannot pay for one in step 6, the president pays (section 13.2)." | restates 13.2.3 wrongly: the company sells its goods first | "The harvester is not protected by rule 10.7.8. If the treasury cannot pay for a forced purchase, rule 13.2.3 applies." |
| 11.3 example 1 | no statement of what is arbitrary | STYLE: an example says which details are arbitrary | Add "The harvester and the cities are arbitrary." |
| 2.1 note | "Playtests have never needed more than 7 villages or 24 roads." | reassurance, not a reminder | Cut (see 1c). |
| Figure 15.1 brief | "Three settlements touch the hex: a village with a TW marker, a town with HH and CC markers." | names 2 settlements | Add the third, or "Two settlements". |

The other examples (4.3, 5.2, 6.4, 8.3, 8.5, 12.2) add no rule, each says what is arbitrary, and their numbers check out.

## 9. Word economy

| Rule | Current | Proposed |
|---|---|---|
| 2.4.3 | "The resource market has, for each good, a price track and a stock bin." | "The resource market has a price track and a stock bin for each good." |
| 2.4.5 | "The goods in no company's hands and not in the market stock are the supply." | "Goods that no company holds and that are not in the market stock are the supply." (or the merged definition in section 2) |
| 2.4.6 | "Each good has 1 price marker on its track. The price marker shows 2 prices for that good:" | "Each good's price cube shows 2 prices:" |
| 2.4.8 | "a company may import it at $60 each, from the supply" | "a company may import it from the supply for $60 each" |
| 2.6.1 step 12 | "Choose a player at random to have the first bid on the first private" | "Choose a random player to bid first on Windfall" |
| 3.2.4 | "The bank's harvesters are these:" | "The bank has these harvesters:" |
| 3.4.3 | "it discards down to the limit at once, during any company's turn" | "it removes harvesters down to the limit at once" ("during any company's turn" adds nothing to "at once") |
| 5.1.6 | "counts 1 certificate toward its owner's certificate limit until it closes, in every phase" | "counts 1 toward its owner's certificate limit until it closes" (or cut; see 1b) |
| 5.2.8 | "When every player but the last to bid is out, the last to bid pays their bid to the bank and takes the private." | "When all other players are out, the last bidder pays their bid to the bank and takes the private." |
| 5.4.5 | "lays 2 roads at no cost, one after the other, each connected to its network (section 10.3). The second road may extend the first." | "builds 2 roads at no cost, each connected to its network (section 10.3)." |
| 6.5.3 | "The buyer pays the bank, in both cases." | "In both cases, the buyer pays the bank." |
| 7.4.1 | "stops a company's share price token entering a space of $110 or more unless the company has markers in enough settlements:" | "stops a share price token from entering a space of $110 or more unless its company has markers in these settlements:" |
| 8.5.2 | "the market exports goods of it from the market stock to the supply. The number is the budget divided by the Sell price, rounded down, or all its stock if it has fewer." | "the market exports that good from the market stock to the supply: the budget divided by the Sell price, rounded down, or all its stock if it has fewer." 8.5.3's table gives the same numbers; consider keeping only the table and making the formula a note. |
| 8.5.6 | "After the end of the OR, the next OR of the set begins." | "Then the next OR of the set begins." |
| 10.1.2 | "The company pays the goods for a build from the goods it holds." | "The company pays for a build with goods it holds." |
| 10.2.1 | "A company's network is every corner it reaches: from each settlement with its marker, along roads, corner to corner." | "A company's network is every corner it reaches along roads from its settlements." |
| 10.4.1 | "goes on a corner of the company's network that has no settlement, and with no settlement at any adjacent corner" | "goes on an empty corner of the company's network with no settlement at an adjacent corner" |
| 12.2.4 | "The bank pays the dividend for each share a player holds, to that player." | "The bank pays each player the dividend for each share they hold." |
| 12.2.7 | "The company keeps the remainder of the proceeds, the amount lost by rounding down, in its treasury." | "The amount lost by rounding down goes to the company's treasury." |
| 13.1.3 | "The company may buy several harvesters, one at a time, while it is under its limit." | "The company buys harvesters one at a time." (the limit is in 13.1.1) |
| 13.1.5 | "A company that has a harvester may not buy one from the bank that its treasury cannot pay for." | "A company with a harvester may not buy one from the bank that it cannot pay for." |
| 13.2.6 | "the president keeps all their own cash, including the money from shares they sold" | "the president keeps their cash, including money from shares they sold" |
| 15.1.9 | "Wherever the bandit ends, if any company with a marker in a settlement touching that hex holds goods, the winner takes 1 good of their choice from 1 of those companies." | "Then, if any company with a marker in a settlement touching the bandit's hex holds goods, the winner takes 1 good from 1 of those companies." |
| 15.1.10 | "gives the good to any started company of their choice except the company it was taken from" | "gives the good to any other started company" |
| 15.1.12 | "The hex under the bandit produces nothing, for every company." | "The hex under the bandit produces nothing." |

## 10. Canonical orders

| Place | Current | Problem | Proposed |
|---|---|---|---|
| 8.5 example | Iron, Meat, Brick, Lumber, Bread | goods out of order | "Brick sells for $25, above the green ceiling: it exports none, has 0 in stock, and rises 2 to $35. Lumber sells for $15 with 20 in stock: it exports 4, leaving 16, and would fall 2, but stops at $10. Meat sells for $10 with 12 in stock: it exports 6, leaving 6, and its price stays. Bread sells for $40 with 0 in stock and stays at $40. Iron sells for $20 with 4 in stock: it exports 3, leaving 1, and its price rises 1 to $25." |
| 11.3 example 2 | "touching Meat, Meat and Brick" | goods out of order | "touching Brick, Meat, and Meat" |
| Figure 11.3 brief | "touching 2 Meat hexes and a Brick hex" | goods out of order | "touching a Brick hex and 2 Meat hexes" |
| Figure 15.1 brief | "a town with HH and CC markers"; "TW's charter ...; HH's holds none; CC's holds 1 Meat" | companies out of data order | "a town with CC and HH markers"; "TW's ...; CC's holds 1 Meat; HH's holds none" |

Phases (yellow, green, brown) and the goods lists in rules are in order everywhere else. Example 8.3 lists companies in operating order, which is its point; leave it.

## Verdict

The rulebook is already plain and close to the house style: no banned AI words, no em dashes, no contractions, no rule-bearing parentheses, consistent numbering and term marks. Its machine-written traces are subtler: about 30 sentences that restate a nearby rule or another chapter, a handful that reassure or explain, and "as usual"/"still"/"and so on" filler. The systematic problems are the missing serial comma (about 40 places, and STYLE.md's own table), "discard" for harvesters, "step" and "marker" used outside their defined meanings, [deal] marked for dealing hexes, and articles in 9 headings. One example (11.3, FH harvest) has a wrong total. Fix those, split the dozen double rules, and the book meets STYLE.md.
