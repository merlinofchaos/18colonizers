# Edit log: rulebook.md, edit of 2026-12-03

Applies rulebook/reviews/accuracy.md, style.md and learner.md to rulebook/rulebook.md. Rule numbers below are the
NEW numbers unless marked "old". New designer questions are in rulebook/open-questions.md under "From the reviews";
the existing entries there were renumbered to the new rules.

## Structure

New chapter order (old chapter in brackets):

1 Overview [1] · 2 Components and setup [2] · 3 Companies and shares [4] · 4 Stock market [7] · 5 Stock Rounds [6] ·
6 Operating Rounds [8.1–8.4, new 6.5] · 7 Step 1 · Trade [9] · 8 Step 2 · Build [10, Home moved first] ·
9 Step 3 · Harvest [11] · 10 Steps 4 and 5 · Sales and dividends [12] · 11 Steps 6 and 7 · Harvesters and storage
[13] · 12 Operating Round end [8.5] · 13 Phases and harvesters [3] · 14 Privates [5] · 15 Game end [14] ·
16 Variants [15] · 17 Glossary [16] · Index.

- The suggested order was kept. Each step of a company's turn got its own chapter, not a section of chapter 6, so
  rule numbers stay at 3 levels (Build alone has 7 sections).
- The end of an OR (exports and prices) moved after the 7 steps, as the learner asked.
- Phase colors (yellow, green, brown) are defined in 1.2.6–1.2.9, because Build and Storage use them before chapter 13.
- Every rule was renumbered by script and every "rule", "section" and "chapter" reference remapped and checked
  against its target.
- New sections: 2.2 Companies (table from data/companies.json), 3.2 Shares board, 4.1 Board, 6.5 First Operating Round.
- Images embedded: goods.png (2.5, wide), shares.png (3.2), charter-TW.png (3.5), stock.png (4.1, wide). Each board's
  parts are described in the rules: 2.5.4–2.5.10 (columns, price cube, Sell and Buy price, outlined start spaces,
  stock bins, end-of-OR panel); 3.2.1–3.2.6 (IPO and Bank pool spaces, par circle, round track); 3.5.1–3.5.3
  (Treasury, Harvester spaces, Goods held, marker spaces with Home); 4.1.1–4.1.2 (rows numbered from the top, par
  spaces, yellow zone, B spaces, blue cap shading, row-end arrows, panels) and 4.3 (moves at row ends, as game.py:102-113).
- Layout: the long component table became a list (tables cannot split across columns and left a half-empty page);
  the shares-board and charter images sit after their rules; the component-overview figure brief moved into 2.1.
  Inline page breaks were tried and do not work (Paged.js reads breaks only from the stylesheet, which I may not edit).

## Accuracy review (24 findings: all applied)

- W1 Harvest example total corrected to 7 goods (1 Lumber, 3 Meat, 3 Iron), and its figure brief to 7.
- W2 Price move row now reads "Pays $0, or withholds | left 1", as on the board (10.3.1).
- W3 7.1.4 lists the exceptions: step 4 sales, the forced-purchase sale, and the storage return.
- W4 Old 9.3.9 cut (the style review called it a restatement); the wrong absolute statement is gone with it.
- W5 Harvesters go on the charter's Harvester spaces (3.5.2), as printed. Open question added.
- W6 Bandit figure brief: 2 settlements.
- M1 8.2.4: a marker may be used as soon as it is placed.
- M2 1.1.3: all 8 companies at every player count.
- A1 5.7.2: selling and then buying nothing is not a pass (game.py:421-431).
- A2 5.1.3 lets the bribe follow a purchase; 16.1.3 keeps the draft's order. Open question added (engine differs).
- A3 5.7.6, 5.7.7: starting a company counts for priority.
- A4 9.2.4, 9.2.6: "the company has not yet worked from that settlement".
- A5 11.2.3 rewritten: the president pays only once their cash covers the rest.
- A6 Old 8.4.3 cut.
- A7 14.4.12 written as the engine does it. Open question added.
- A8 14.4.7: Highway Team does not end trading.
- Cross-references: [deal] unmarked in the random island; glossary Private auction 14.2.1, Priority 5.1.1 and 5.7.6,
  Bank 2.6.1–2.6.2, Marker "a company's piece in a settlement slot", Connected worded as 8.3.4, figure brief "the
  example above".
- Setup handling: markers start on the charter's marker spaces; the first marker comes from the Home space (3.5.3).

## Style review (about 220 findings; all applied except the 6 below)

Applied in full: restatements cut (1a, 1b), reassurance and explanation cut (1c: playtest note, no ports, start in any
SR, top of the market, every other rule unchanged, "anywhere to use it", "what other companies harvest"), filler cut
(1d), rhythm triplets (1e), vocabulary (remove for harvesters, price cube, flip, 1-space move, "does these in order",
operating company defined, work defined and marked, one supply definition, privates in the glossary, Usable column),
conditions before effects (3a), if for when (3b), modal words (3c), each and every (3d), the serial comma throughout,
numbers and symbols (4b), US idiom (around, farther), list forms (5), all 17 headings (6), double rules split (7a, main
ones), pointer rules removed (7b), examples (8), word economy (9) and canonical orders (10). The two price-move tables
became one (10.3.1); the stock market chapter points to it in a note.

Then a further pass for AI language and repeats:
- Cut or merged (old numbers): 3.2.3 (harvester's phase), 3.3.3–3.3.4 (became a note), 3.4.3/3.4.5 (folded into 13.3.4),
  4.2.4 pointer, 4.3.5 (money to the bank; kept once in 5.5.3), 4.5.3–4.5.4, 5.1.6, 1.2.5 (ORs per set, now only in
  13.1.1), 6.3.8 (same as 6.3.7), 6.6.5–6.6.6, 8.1.2 (a phase change does not change the set), 8.4.3, 9.2.6, 9.3.7, 9.3.9, 10.1.3–10.1.5, 10.2.4, 10.3.4, 10.6.2, 10.7.5–10.7.7, 11.2.8,
  12.2.1's second sentence, 12.3.2, 13.1.7, 13.2.7, 13.3.4, 14.1.4, 15.1.11, 15.2.5, "also" in the charter note.
- The open-slot rounding sentence (old 10.6.3) cut: no remainder can arise (see open-questions.md, 8.7.3).
- "Must have a marker on the island", stated 6 times, is now one rule (6.4.6).
- Export budget formula became a note; the printed table is the rule (12.1.2).
- Common words no longer bolded at every use: [term] marks are on definitions and on uses within a term's own
  section, so the index lists useful rule numbers ("company" went from 200 entries to 13).
- Examples no longer end with "The company and the X are arbitrary."

Not applied:
1. 1.2.6 "There is no phase 7." Kept: the draft states it, and players will look for phase 7.
2. Renaming the round marker and priority marker. Component names are the designer's call.
3. 6.3.6 "The back shows that it has operated" was rephrased ("it has operated in this OR. Its president flips...")
   rather than cut: without it the flip has no meaning at the table.
4. "Add what is arbitrary" to the 2+2 example: the designer's instruction to drop boilerplate takes precedence; no
   detail there can be mistaken for a rule.
5. Some low-priority double rules (7a's second list) are kept as a rule plus a short gloss: 2.1.2, 2.1.3, 2.3.5,
   2.3.7, 2.5.2, 2.5.7, 4.4.2, 5.4.5, 7.3.8, 13.2.2, 13.2.4, 13.2.6, 14.2.2, 14.4.4, 16.1.2, 16.1.4, and the
   "This is the company's build action" privates.
6. STYLE.md's own vocabulary table lacks the serial comma. STYLE.md is not mine to edit.

## Learner review

Stuck (13 items, all applied): company table (2.2) and "differ only in name, color, and symbol"; the stock market shown
and described (4.1); round track on the shares board (3.2.6, 2.1.1); price cube (2.5.7); making change (2.5.3); par
discs (2.1.4, from design/Tokens.dc.html); home and yellow zone now defined before use; rust defined (13.3.3);
Settlers' home on a coast corner (14.4.9); Usable column; priority after the auction (14.2.12); player aids (2.1.5).

Misread risks (13 items, all applied): withhold row (10.3.1); first OR's $0 and left 1 stated (6.5.1, 9.1.2); a company
that cannot build its home goes on to steps 5 and 6 (8.1.5, 8.1.7); 8.4.3 cut; sell-then-pass (5.7.2); start counts
for priority (5.7.6); private closes whoever uses it (14.1.6), payment is an open question; "along roads, any
company's" (8.3.1); one price-move table; $0 private must be taken (14.2.11); home by upgrade must take the slot (8.1.3,
already there); Ann's 3 single shares (5.4 example); "by this company" in 9.2.4.

Order (6 items): applied as described under Structure. Private abilities stay in chapter 14 with the auction, as the
suggested order puts them; 1.2.1 points to the auction.

Examples (12 asked): added a company's first OR (6.5, checked against game.py: $80 par, $79 of goods at starting Buy
prices, home village, no harvest, pays $0, $80 to $75, forced 1 for $40, $681 left), price cap as text (4.4), slot fee
split (8.7), and forced purchase (11.2). Not added: a full first SR, road and network growth, upgrading another
company's village, two harvesters at one settlement, a deal and a step 4 sale between companies, a phase change with
rusting, and priority after an SR. Each needs a figure or more board context than text gives; they are good candidates
for the next pass.

Too much (13 items): all applied (repeats cut, budget formula a note, boilerplate gone, "10 mm" gone from the glossary,
13.2.5 old placed last in its section). Abilities, tie-breaks and edge-of-board moves stay in the rules; the player aid
and board already carry them.

After reading, questions 1–14: answered in the rules (2.2, 4.1, 3.2.6, 2.5.7, 2.5.3, 6.5.1, 8.1.5, 10.3.1, 5.7.2,
5.7.6, 14.1.6, 14.4.9, 14.2.11, 2.1.5) except whether a private's user may pay its owner, which is in open-questions.md.

## Figures

- Removed: the mid-game TW charter brief (the real charter image now shows every space it labeled).
- Fixed: harvest total 7 and goods in canonical order; bandit brief (2 settlements, CC before HH); share sale ("the $90
  par space in row 4"); stock corners (rows named, $200 turns up to $225); price-cap brief points to the new text
  example; end-of-OR brief ("the example above").
- Kept: component overview (now in 2.1), hex and corner, settlements, setup, stock corners, price cap, share sale,
  network, harvest, end of OR, bandit.
