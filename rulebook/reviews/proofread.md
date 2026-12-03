# Final proofread, 2026-12-03

A fresh read of rulebook/rulebook.md after the edit, against STYLE.md, rules-draft.md, data/*.json, and the printed
boards (the stock market, resource market, shares board, and charter images in the book).

## AI language and padding (9)

- 1.2.6: cut "There is no phase 7." It restated "phases 1–6 and 8".
- 2.3.8: "may work each hex that touches that corner: take goods from it" used a colon to define. Now "may work each
  hex that touches its corner, taking goods from that hex in a harvest".
- 2.6.2: cut "directly".
- 10.2.9 cut ("A company with no proceeds pays $0"). 10.2.3 and the 10.3.1 table already cover it.
- 12.1.2 note: cut "Above $20 in yellow and green, and above $25 in brown, nothing is exported." The table shows it.
- 12.1 example: 4 colons used for drama ("too high to export in green: it exports none") are now plain sentences.
- 13.2.6: cut "The 4+4 is unlimited." The table says so.
- 14.1.4 cut ("At the start of each OR, the bank pays each private's owner its income"). It repeated 6.2.1 word for
  word. 14.1.5–14.1.7 are now 14.1.4–14.1.6.
- 14.4.7: cut "is used in step 2". 14.3.6 says so. Now "Highway Team may be used before or after the build action."

## Errors from the edit (7)

- Missing rule (rules-draft.md §12): "Reaching the top of the stock market does not end the game." Added to 4.3.3: "a
  move right does not move it, and the game does not end."
- 8.2.2 said every build is paid with goods, which contradicts the open slot's fee in money (8.7.2). Now "pays for
  roads, a village, or an upgrade with goods it holds."
- 8.3.1 "along roads, any company's" contradicted 2.4.2 (roads belong to no one). Now "along any roads".
- 5.3.6 read as "once the pool would pass 5 shares, a player may not sell any shares of the company". Now it forbids
  only the share that would put a 6th share in the pool.
- 12.1.2 "If the market stock has fewer" had nothing to be fewer than. The rule now names the number the table gives.
- 10.3.1 table: the first column was headed "Step 5", but the rule says the token moves by the total paid out. The
  header is now "Total paid out", and the rows read "$0, paid or withheld", "More than $0 and less than the share
  price", and so on.
- The component overview figure brief pointed to "the table above". The components are a list, so it now points to
  rule 2.1.1.

Renumbering: 14.1.5 to 14.1.4 (cited in the note under 13.3), and 14.1.6 to 14.1.5 (the glossary's "Close" entry and
open-questions.md). No other rule moved.

Checked and correct: every "rule", "section", "chapter", and "sections" reference in the text and notes; every glossary
reference; every rule number in open-questions.md.

Compared against rules-draft.md section by section. Apart from the top-of-the-market rule above, every rule in the
draft appears in the book. Draft text that explains a rule, such as "that is why trading comes before building", was
left out on purpose.

Numbers checked against data: market prices, starting prices and stock, export table (budget ÷ price, with the ceiling),
price-change bands, stock market rows, par spaces and B rows, price caps, harvester prices, copies, and rust phases,
phase limits and ORs, storage limits, privates, build costs, slot fees, player counts, cash, and certificate limits,
component counts (35 harvester cards = 8+4+4+2+3+2+12; 24 hexes; random island 4/5/6/5/4).

## Style (3)

- 2.1.1: "19 terrain hexes, and 5 spares" is now "19 terrain hexes and 5 spare hexes".
- 2.5.4: removed the comma before "and" in a list of 2.
- 5.2.1: "Each share certificate counts 1" could include the president's certificate, which the next bullet counts.
  Now "Each 1-share certificate counts 1".

## Examples and figure briefs

Recomputed all 12 examples (TW float, price cap, change of president, operating order, first OR, 2 harvests, slot fee,
dividend, forced purchase, end of OR, auction) and all 11 figure briefs, against the stock market rows and the
starting prices. All numbers are right. One finding is not fixed: STYLE.md asks every example to say which of its
details are arbitrary, and none does.

## Layout (tools/rulebook/book.css, and divs in rulebook.md)

- `::: keep` (break-inside: avoid) wraps each lead-in rule with its table or list: 2.2.1, 2.5.8, 2.7.2, 2.7.3, 4.4.1,
  6.4.2, 8.2 (heading, 8.2.1, and table), 10.3.1, 11.2.3, 12.1.1, 12.1.2, 12.1.3, 13.1.1, 13.2.3, 13.3.4, 14.1.2, and
  15.1.2. This fixes 12.1.2 parted from its export table and 8.2.1 parted from its cost table.
- Chrome's columns ignored break-after: avoid on headings. Each h3/h4 now carries an invisible 14 mm tail inside its
  unbreakable box, with a negative margin that gives the space back. A heading no longer lands at a column foot (this
  fixes "8.2 Build actions", "4.4 Price caps", "5.1 Player turn", and "15.2 Broken bank").
- The same tail on h2 does not work at a page foot under Paged.js. Chapters 13, 14, and 16 carry `{.newpage}`
  (h2.newpage: break-before: page). Each of these headings had landed at a page foot.
- Rule paragraphs no longer split across a column or page (this fixes "exchange." stranded alone at the top of a
  page, from 5.4.4).
- Table of contents: "Contents" stood alone on page 2, with the list on page 3. The book's title entry holds the whole
  list and had break-inside: avoid. That now applies to each chapter entry instead.

Result: 24 pages (25 before). No heading at a column or page foot, no table or list parted from its lead-in, and no
1-line widow. Pages left partly empty: 17 (before chapter 13), 18 (before 14), and 20 (before 16).

Fragile: the `{.newpage}` marks are set by hand for this text. If the text above chapter 13 changes by more than a few
lines, check them again.
