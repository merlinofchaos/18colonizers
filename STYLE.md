# 18Colonizers house style

How every word players read is written: the rulebook, the player aid, boards, charters, cards, privates, the mod's
messages and panels. Read this before writing or editing any of them.

It follows Michael "Curby" Lee's *Board Game Editing Style Guide* (CC-BY-NC-SA, https://cur.by/styleguide), adapted
with the designer's decisions below. Where this file and the guide differ, this file wins.

## Principles

- **Reduce cognitive load.** Everything serves a player learning or looking up a rule. Shorter and plainer wins.
- **No extraneous information.** Cut what is obvious, repeated elsewhere on the same component, or printed on a
  component the player is already looking at. A component says only what is needed while using it.
- **Frame first.** Introduce the context, then the detail. Conditions come before effects:
  "If the bank breaks in an SR: play the next OR set", not "Play the next OR set if...".
- **Templating.** Things that work the same are written the same; things that differ are written differently.
  Once a pattern is chosen (a list form, a "condition: effect" line), use it everywhere it applies.

## The game

- Title: **18Colonizers**. Subtitle: **Robber Barons of Isla Dorada**.
- The bandit is a minor variant, never central; it is "the bandit" in all text ("robber" only in code).

## Vocabulary: one term, one meaning

| Use | Not | Notes |
|---|---|---|
| Stock Round (SR), Operating Round (OR) | stock round, operating round | Capitalized. Spell out with the acronym at first use on each component or rulebook section. |
| OR set | set of operating rounds | 1 to 3 ORs between Stock Rounds |
| phase | | Only the game phases 1 to 8 (the harvester rows). Never a part of a turn. |
| step | phase | The 7 numbered parts of a company's turn: Trade, Build, Harvest, Sell, Pay or withhold, Buy harvesters, Storage. "build step", not "build phase". |
| start a company | par a company | The act. "par price" and "par disc" stay. |
| par price | par value | |
| share price token, price token | marker (for this) | On the stock market. "Flip stock market tokens" at the end of an OR. |
| marker | token (for this) | A company's 10 mm marker on the island |
| par disc | | Beside a company's IPO space |
| closes, close | goes bankrupt, fails, folds | A company closes; a private closes |
| IPO shares, Pool shares | bank pool shares | "Pool" capitalized in "Pool shares"; the board heading is "Bank pool" |
| harvester | train | |
| price cube | price marker | The cube marking a good's price on the resource market |
| remove (harvesters) | discard | A rusted or excess harvester is removed from the game |
| harvested goods | new goods, goods just harvested | |
| Buy price, Sell price | pay price, receive price | The resource market's two prices |
| import | | Buying a good the market has none of, at $60 |
| return (goods to the market) | discard | "Discard" is only for cards from a hand, which this game does not have |
| bribe | bid (for the bandit) | |
| take, give | steal | The bandit's winner takes a good from one company and gives it to another |
| settlement | | Village, town, and city are kinds of settlement |
| network | | A company's network: everywhere roads reach from settlements with its marker |
| Private auction | auction round | |

**Canonical orders** (use them wherever several appear together, including icons):
- Goods: **Brick, Lumber, Bread, Iron, Gold**, from the most common to the rarest, as on the resource market.
- Companies: the data order (TW, CC, HH, FH, AS, SV, RC, LP).
- Phase colors: yellow, green, brown.

## Sentences

- American English: color, center, neighbor, modeled, canceled, toward, afterward, -ize.
- Short sentences, one action each. Active voice by default.
- **Person.** Components describing a company's turn use the third person ("its network", "the company keeps
  the remainder"). The rulebook uses the third person ("the player", "the president", "the company"), with
  singular "they".
- **may** allows; **may not** forbids; **cannot** is impossible; **must** compels (sparingly: every rule is already
  required). Never **should** in rules.
- **when** for set times, **whenever** for repeated triggers, **if** for what may not happen, **at** for a point in time.
- **each** for members one by one; **every** or **all** for the group as a whole.
- No contractions. No Latin abbreviations (e.g., i.e.) in game text. No "&".
- Serial comma in lists of three or more.

## No AI language

The designer wants this removed zealously. Write like a person explaining a game across the table.
- **Words to avoid:** delve, crucial, essential, vital, key (as an adjective), robust, seamless, comprehensive,
  leverage, utilize, facilitate, navigate, landscape, realm, tapestry, journey, embark, unlock, empower, elevate,
  streamline, enhance, ensure, foster, showcase, intricate, nuanced, myriad, plethora, pivotal, paramount,
  strategic(ally), dynamic, engaging, immersive, thrilling, exciting.
- **Phrases to avoid:** "it's worth noting", "note that", "keep in mind", "it is important to", "in essence",
  "in other words", "simply", "just", "of course", "remember that", "be sure to", "whether you're ... or ...",
  "not only ... but also", "from ... to ...", "at its core", "when it comes to", "plays a role", "a variety of".
- **Patterns to avoid:** triplets for rhythm ("fast, fun, and strategic"); a sentence restating the one before;
  summaries that end a section ("In short, ..."); questions to the reader; hype and praise of the game;
  hedging ("generally", "typically", "usually") where a rule is exact; colons and em dashes used for drama;
  bolding phrases for emphasis rather than to mark a defined term.
- A rule states what happens. It does not explain why, sell the game, or reassure the reader.

## Numbers and symbols

- Digits for counts and game values: "1 good", "2 cities", "3 towns". Spell out a number that begins a sentence.
- Money: "$60", "$1"; multiples as "2× par", "10× par" (the multiplication sign, not "x").
- Ranges with an en dash: "1–3", "8–14". Harvesters as written on the cards: "2+1", "4+4".
- The middle dot " · " separates a step number from its name ("5 · Pay or withhold") and tags in headings.
- No em dashes.

## Lists and punctuation

- Numbered lists for sequences; bullets when order does not matter.
- One form per list: all fragments or all sentences. **Fragments take no final period**; sentences do.
- A colon means "if this: then that" ("Bank breaks in an OR: finish this OR set") or introduces a list.
- A semicolon joins two parts of one item.
- **Parentheses only remind; they never introduce a rule.** If it is a rule, give it its own sentence or item.

## Headings and emphasis

- Headings are noun phrases, without articles and without a trailing colon ("Bandit", not "The bandit:").
  "Start company" is the designer's exception.
- Bold for headings, step names and key terms where they are defined. Nothing underlined.
- Examples and notes are set apart and never add a rule. An example says which of its details are arbitrary.

## Components

- Every component uses the rulebook's terms and templates.
- Text sits clear of art and of other text (watch descenders under a title).
- Icons and text are centered together; things that line up in a row share a center line.

## Rulebook

The rulebook (`rulebook/rulebook.md`, built by `node tools/gen-rulebook.mjs`) is one book in 18xx order, with every
rule numbered (`**5.3.2**`), defined terms marked `[term]{.term}` (they build the index), callouts `::: example`,
`::: variant`, `::: note`, and `::: figure-todo` for images still to be made. Variants have their own chapter.
`rules-draft.md` stays the design source; the rulebook must agree with it and with the engine.
