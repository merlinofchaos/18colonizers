#!/usr/bin/env bash
# Render the print sheets (print/cards/*.html, from tools/gen-print.mjs) to true-size PDFs with headless Chrome,
# after 18Dragon's render-pdfs.sh. The sheets are exactly US Letter with @page {margin: 0}; an app that adds its
# own margins would push each sheet onto a blank extra page and break duplex registration, so print the PDFs.
#
#   tools/render-pdfs.sh [name ...]     # default: every deck
#
# Print settings: US Letter, scale 100% / actual size (NOT fit to page).
#   cards-single.pdf, charters.pdf         single-sided
#   harvesters-duplex.pdf, privates-duplex.pdf   two-sided, flip on the LONG edge
set -euo pipefail
cd "$(dirname "$0")/.."

CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
[ -x "$CHROME" ] || { echo "Google Chrome not found at $CHROME" >&2; exit 1; }

DECKS=("$@")
[ ${#DECKS[@]} -gt 0 ] || DECKS=(cards-single harvesters-duplex privates-duplex charters)

status=0
for name in "${DECKS[@]}"; do
  src="print/cards/$name.html"
  [ -f "$src" ] || { echo "missing $src: run node tools/gen-print.mjs first" >&2; exit 1; }
  "$CHROME" --headless --disable-gpu --no-pdf-header-footer --virtual-time-budget=5000 \
    --print-to-pdf="print/cards/$name.pdf" "file://$PWD/$src" >/dev/null 2>&1
  pages=$(pdfinfo "print/cards/$name.pdf" 2>/dev/null | awk '/^Pages:/{print $2}')
  size=$(pdfinfo "print/cards/$name.pdf" 2>/dev/null | awk '/^Page size:/{print $3 "x" $5}')
  sheets=$(grep -o 'class="sheet"' "$src" | wc -l | tr -d ' ')
  echo "wrote print/cards/$name.pdf (${pages:-?} pages of ${size:-?} pt; the html has $sheets sheets)"
  if [ "${pages:-}" != "$sheets" ]; then echo "  ERROR: page count != sheet count: look for blank pages" >&2; status=1; fi
  if [ "${size:-}" != "612x792" ]; then echo "  ERROR: pages are not US Letter portrait (612 x 792 pt)" >&2; status=1; fi
done
exit $status
