#!/usr/bin/env bash
# Render the print sheets to true-size PDFs with headless Chrome, after 18Dragon's render-pdfs.sh:
#   print/cards/*.html   from tools/gen-print.mjs   (cards and charters)
#   print/boards/*.html  from tools/gen-boards.mjs  (boards and player aid)
# The sheets are exactly US Letter with @page {margin: 0}; an app that adds its own margins would push each sheet
# onto a blank extra page and break duplex registration, so print the PDFs.
#
#   tools/render-pdfs.sh [dir/name ...]     # e.g. cards/charters; default: every file below
#
# Print settings: US Letter, scale 100% / actual size (NOT fit to page).
#   cards/cards-single, cards/charters, boards/stock-market, boards/shares, boards/resource-market, boards/revenue-track: single-sided
#   cards/harvesters-duplex, cards/privates-duplex, boards/player-aid: two-sided, flip on the LONG edge
set -euo pipefail
cd "$(dirname "$0")/.."

CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
[ -x "$CHROME" ] || { echo "Google Chrome not found at $CHROME" >&2; exit 1; }

DECKS=("$@")
[ ${#DECKS[@]} -gt 0 ] || DECKS=(cards/cards-single cards/harvesters-duplex cards/privates-duplex cards/charters
  boards/stock-market boards/shares boards/resource-market boards/revenue-track boards/player-aid)

status=0
for name in "${DECKS[@]}"; do
  src="print/$name.html"
  [ -f "$src" ] || { echo "missing $src: run node tools/gen-print.mjs and tools/gen-boards.mjs first" >&2; exit 1; }
  "$CHROME" --headless --disable-gpu --no-pdf-header-footer --virtual-time-budget=5000 \
    --print-to-pdf="print/$name.pdf" "file://$PWD/$src" >/dev/null 2>&1
  pages=$(pdfinfo "print/$name.pdf" 2>/dev/null | awk '/^Pages:/{print $2}')
  size=$(pdfinfo "print/$name.pdf" 2>/dev/null | awk '/^Page size:/{print $3 "x" $5}')
  sheets=$(grep -o 'class="sheet"' "$src" | wc -l | tr -d ' ')
  if grep -q 'size:letter landscape' "$src"; then want=792x612; else want=612x792; fi
  echo "wrote print/$name.pdf (${pages:-?} pages of ${size:-?} pt; the html has $sheets sheets)"
  if [ "${pages:-}" != "$sheets" ]; then echo "  ERROR: page count != sheet count: look for blank pages" >&2; status=1; fi
  if [ "${size:-}" != "$want" ]; then echo "  ERROR: pages are not US Letter as the html asks ($want pt)" >&2; status=1; fi
done
exit $status
