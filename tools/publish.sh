#!/usr/bin/env bash
# Publish the TTS art to the gh-pages branch and build the save other players can load.
#   tools/publish.sh [--install]     --install puts it in TTS's Saves as "18Colonizers online.json"
# Art is named by its contents and old files are kept, so a game in progress never loses its pictures.
set -euo pipefail
cd "$(dirname "$0")/.."
BASE="https://raw.githubusercontent.com/merlinofchaos/18colonizers/gh-pages"
tools/test.sh
TMP="$(mktemp -d)"
trap 'git worktree remove --force "$TMP" 2>/dev/null || true' EXIT
git fetch -q origin gh-pages 2>/dev/null || true
if git rev-parse -q --verify origin/gh-pages >/dev/null; then
  git worktree add -q --detach "$TMP" origin/gh-pages
else
  git worktree add -q --detach "$TMP"
  (cd "$TMP" && git checkout -q --orphan gh-pages-new && git rm -rfq .)
fi
cp print/tts/live/* "$TMP/"
(cd "$TMP" && git add -A && if git diff --cached --quiet; then echo "art: nothing new"; else git commit -q -m "TTS art" && git push -q origin HEAD:gh-pages && echo "art: published"; fi)
git worktree remove --force "$TMP"; git branch -qD gh-pages-new 2>/dev/null || true
node tools/gen-tts.mjs --base-url "$BASE" --out 18colonizers-online ${1:+"$1"}
echo "checking every file the save asks for..."
bad=0; n=0
for f in print/tts/live/*; do
  n=$((n + 1))
  for try in 1 2 3 4 5 6; do
    if curl -sf -o "/tmp/18c_check" "$BASE/$(basename "$f")" && cmp -s /tmp/18c_check "$f"; then continue 2; fi
    sleep 5
  done
  echo "  not served correctly: $(basename "$f")"; bad=1
done
[ $bad = 0 ] && echo "all $n files are online and identical"
exit $bad
