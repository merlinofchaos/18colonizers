"""A league of advice files. Each starts as a copy of instructions.md. The files play a series of games, their seats
rotating from game to game; after each game, each file's player reviews it (its own reasoning, the public record, the
results, its own earlier change notes, never another file) and edits its own file. Then the files, frozen, play a final
tournament.

  python3 engine/train.py init NAME [--files 4] [--changes FILE] [--seed 7000]
  python3 engine/train.py run NAME [--games 10]       play and review until the league has played that many games
  python3 engine/train.py final NAME [--games 4]      the frozen files against each other, seats rotating
  python3 engine/train.py baseline NAME [--games 2]   each frozen file against three players of the original advice
  python3 engine/train.py show NAME                   standings, versions, sizes

Leagues live in engine/leagues/NAME (git-ignored): league.json, advice/<file>/vNN.md, advice/<file>/log.md, and the
matches under matches/. Every step is saved, so a run that stops can be run again and goes on from where it was.
"""
import argparse
import difflib
import json
import sys
from pathlib import Path

import view
from match import Match
from seats import INSTRUCTIONS, call_claude

HERE = Path(__file__).resolve().parent
LEAGUES = HERE / "leagues"
CAP = 8000          # words an advice file may grow to, unless the league sets its own ("cap" in league.json, or init --cap)
LETTERS = "ABCDEFGH"
EDITS = {"type": "object", "required": ["edits", "summary"], "additionalProperties": False, "properties": {
    "edits": {"type": "array", "items": {"type": "object", "required": ["find", "replace", "why"], "additionalProperties": False, "properties": {
        "find": {"type": "string"}, "replace": {"type": "string"}, "why": {"type": "string"}}}},
    "summary": {"type": "string"}}}


def words(t):
    return len(t.split())


class League:
    def __init__(self, name):
        self.root = LEAGUES / name
        self.name = name
        self.meta = json.loads((self.root / "league.json").read_text())

    @classmethod
    def init(cls, name, files=4, changes=None, seed=7000, cap=CAP):
        root = LEAGUES / name
        root.mkdir(parents=True, exist_ok=False)
        base = INSTRUCTIONS.read_text()
        for f in LETTERS[:files]:
            (root / "advice" / f).mkdir(parents=True)
            (root / "advice" / f / "v00.md").write_text(base)
            (root / "advice" / f / "log.md").write_text(f"# Advice file {f}: its changes, game by game\n")
        (root / "league.json").write_text(json.dumps({"files": list(LETTERS[:files]), "changes": changes or {}, "seed": seed,
                                                      "played": 0, "version": {f: 0 for f in LETTERS[:files]}, "games": [], "finals": [], "baseline": [], "cap": cap}, indent=1) + "\n")
        return cls(name)

    @property
    def cap(self):
        return self.meta.get("cap", CAP)

    def save(self):
        (self.root / "league.json").write_text(json.dumps(self.meta, indent=1) + "\n")

    def path(self, f, v=None):
        return self.root / "advice" / f / f"v{self.meta['version'][f] if v is None else v:02d}.md"

    # ---- a game
    def play(self, name, order, seed, effort):
        """order[k] is the file seat k plays ("original": the advice every file started from). Returns the finished match."""
        mroot = self.root / "matches"
        if not (mroot / name).exists():
            seats = [{"model": "opus", "effort": effort, "advice": str(self.path(self.meta["files"][0], 0) if f == "original" else self.path(f))} for f in order]
            Match.new(name, seats, seed, changes=self.meta["changes"], root=mroot)
        m = Match(name, root=mroot)
        out = m.run(budget=5000, dollars=1000)
        if out != "over":
            sys.exit(f"{name}: {out}")
        return m

    def standings(self, m):
        g = m.g
        return sorted(range(g.n), key=g.worth, reverse=True), [g.worth(s) for s in range(g.n)]

    # ---- a review: one file's player edits its own file
    def review(self, f, m, k, game_no, effort):
        g = m.g
        rank, worth = self.standings(m)
        place = rank.index(k) + 1
        mine = [d for d in m.decisions if d["seat"] == k and not d.get("auto")]
        history = "\n".join(f"OR {d['or']} (SR {d['sr']}) {d['kind']}: {json.dumps(d['actions'])} {d.get('why', '')}" for d in mine)[-60000:]
        public = "\n".join(g.log)[-40000:]
        text = self.path(f).read_text()
        notes = (self.root / "advice" / f / "log.md").read_text()[-12000:]
        changed = self.changes(f)
        system = ("You are improving a playbook of advice for one player of the board game 18Colonizers. The rules and the island of the game "
                  "just played follow.\n\nTHE RULES\n\n" + view.rules_text() + "\n\n" + view.island(g))
        prompt = (f"You just played game {game_no} as seat {k}, following the ADVICE FILE below, which is yours alone. You finished {place} of {g.n}. "
                  "Results: " + ", ".join(f"seat {s} ${worth[s]}" for s in rank) + ".\n\n"
                  "YOUR DECISIONS AND YOUR REASONS:\n" + history + "\n\nWHAT EVERYONE COULD SEE (the public record of the game):\n" + public
                  + "\n\nYOUR EARLIER CHANGE NOTES:\n" + notes
                  + "\n\nEVERYTHING YOU HAVE CHANGED SO FAR, against the original advice (- original, + yours):\n" + (changed or "nothing yet")
                  + "\n\nYOUR ADVICE FILE (" + str(words(text)) + f" words; it may grow to {self.cap}):\n" + text
                  + "\n\nWork out why you won or lost: which decisions mattered, which advice helped, which misled you, and what was missing. "
                  "Then improve the advice file with edits. Each edit replaces one exact piece of the file (find, copied exactly, and found only once) "
                  "with new text (replace); to add, find a nearby sentence and replace it with itself plus the new text; to delete, replace with nothing. "
                  "You may undo any earlier change, or put back the original wording, if this game shows it misled you. "
                  "Prefer advice that helps you analyze a position over fixed recipes that will fail when the position differs. One game proves little: "
                  "change what the game shows clearly, and say how sure you are in each edit's why. Keep it true to the rules. "
                  f"If the file is near {self.cap} words, cut what matters least to make room. Then a summary, in a few sentences, of what you learned.")
        ans, use = call_claude(system, prompt, EDITS, "opus", effort)
        text, done, skipped = self.apply(text, ans)
        # then a pass that looks only for contradictions, and resolves them
        cprompt = ("Here is your advice file for 18Colonizers, just revised. Read it looking ONLY for contradictions: two pieces of advice that pull "
                   "in opposite directions without saying when each applies, a newer change that conflicts with older text, or advice that conflicts "
                   "with the rules. For each one, resolve it with an edit: reconcile them by saying when each applies, or remove the weaker. "
                   "Change nothing else. If there are none, return no edits. In the summary, list each contradiction you found and what you did "
                   "about it.\n\nYOUR ADVICE FILE:\n" + text)
        cans, cuse = call_claude(system, cprompt, EDITS, "opus", effort)
        text, cdone, cskipped = self.apply(text, cans)
        v = self.meta["version"][f] + 1
        (self.root / "advice" / f / f"v{v:02d}.md").write_text(text)
        self.meta["version"][f] = v
        log = (f"\n## After game {game_no} (seat {k}, {place} of {g.n}): v{v:02d}, {words(text)} words\n\n"
               + (ans.get("summary", "") if isinstance(ans, dict) else "(no answer)") + "\n\n"
               + "".join(f"- {e['why']}\n" for e in done) + ("".join(f"- skipped: {s}\n" for s in skipped))
               + "\nContradictions: " + (cans.get("summary", "") if isinstance(cans, dict) else "(no answer)") + "\n"
               + "".join(f"- {e['why']}\n" for e in cdone) + ("".join(f"- skipped: {s}\n" for s in cskipped)))
        with open(self.root / "advice" / f / "log.md", "a") as fh:
            fh.write(log)
        return {"file": f, "seat": k, "place": place, "edits": len(done), "skipped": len(skipped), "contradictions": len(cdone),
                "usd": (use.get("usd") or 0) + (cuse.get("usd") or 0)}

    def apply(self, text, ans):
        """Each edit replaces text found exactly once; one that can't be found, or would pass the cap, is skipped."""
        done, skipped = [], []
        for e in (ans.get("edits", []) if isinstance(ans, dict) else []):
            n = text.count(e["find"]) if e["find"] else 0
            new = text.replace(e["find"], e["replace"]) if n == 1 else None
            if new is None:
                skipped.append(f"not found exactly once ({n}): {e['find'][:80]!r}")
            elif words(new) > self.cap:
                skipped.append(f"over {self.cap} words: {e['find'][:80]!r}")
            else:
                text = new
                done.append(e)
        return text, done, skipped

    def changes(self, f):
        """The file now against the original, as a compact diff."""
        old, new = self.path(f, 0).read_text().splitlines(), self.path(f).read_text().splitlines()
        return "\n".join(l for l in difflib.unified_diff(old, new, lineterm="", n=0) if not l.startswith(("---", "+++", "@@")))[-30000:]

    # ---- the series, and the final
    def run(self, games, effort="low", review_effort="medium"):
        files = self.meta["files"]
        while self.meta["played"] < games:
            n = self.meta["played"] + 1
            order = [files[(k + n - 1) % len(files)] for k in range(len(files))]   # seats rotate game to game
            name = f"{self.name}-g{n:02d}"
            m = self.play(name, order, self.meta["seed"] + n, effort)
            rank, worth = self.standings(m)
            reviews = [self.review(f, m, k, n, review_effort) for k, f in enumerate(order)]
            self.meta["games"].append({"game": n, "match": name, "order": order, "worth": worth,
                                       "places": {order[k]: rank.index(k) + 1 for k in range(len(order))}, "reviews": reviews})
            self.meta["played"] = n
            self.save()
            print(f"game {n}: " + ", ".join(f"{order[k]} seat {k} {rank.index(k) + 1}th ${worth[k]}" for k in range(len(order))), flush=True)

    def final(self, games, effort="low"):
        files = self.meta["files"]
        while len(self.meta["finals"]) < games:
            n = len(self.meta["finals"]) + 1
            order = [files[(k + n - 1) % len(files)] for k in range(len(files))]
            name = f"{self.name}-f{n:02d}"
            m = self.play(name, order, self.meta["seed"] + 500 + n, effort)
            rank, worth = self.standings(m)
            self.meta["finals"].append({"game": n, "match": name, "order": order, "worth": worth,
                                        "places": {order[k]: rank.index(k) + 1 for k in range(len(order))}})
            self.save()
            print(f"final {n}: " + ", ".join(f"{order[k]} {rank.index(k) + 1}th ${worth[k]}" for k in range(len(order))), flush=True)

    def baseline(self, games, effort="low"):
        """Each frozen file plays with three players of the original advice, its seat moving round from game to game."""
        done = self.meta.setdefault("baseline", [])
        for j in range(games):
            for i, f in enumerate(self.meta["files"]):
                name = f"{self.name}-b{f}{j + 1}"
                if any(r["match"] == name for r in done):
                    continue
                seat = (j + i) % len(self.meta["files"])
                order = ["original"] * len(self.meta["files"])
                order[seat] = f
                m = self.play(name, order, self.meta["seed"] + 900 + 10 * j + i, effort)
                rank, worth = self.standings(m)
                done.append({"match": name, "file": f, "seat": seat, "place": rank.index(seat) + 1, "worth": worth[seat],
                             "best_original": max(w for k, w in enumerate(worth) if k != seat)})
                self.save()
                print(f"baseline {name}: {f} at seat {seat} finished {rank.index(seat) + 1} of {len(order)} (${worth[seat]})", flush=True)

    def show(self):
        L = [f"League {self.name}: {self.meta['played']} games played, {len(self.meta['finals'])} finals"]
        for part in ("games", "finals"):
            rows = self.meta[part]
            if not rows:
                continue
            L.append(f"\n{part}:")
            for f in self.meta["files"]:
                ps = [r["places"][f] for r in rows]
                L.append(f"  {f}: places {ps}, mean {sum(ps) / len(ps):.2f}, wins {ps.count(1)}")
        rows = self.meta.get("baseline", [])
        if rows:
            L.append("\nagainst the original advice (2.5 is no better than it):")
            for f in self.meta["files"]:
                ps = [r["place"] for r in rows if r["file"] == f]
                if ps:
                    L.append(f"  {f}: places {ps}, mean {sum(ps) / len(ps):.2f}, wins {ps.count(1)} of {len(ps)}")
        L.append("\nfiles: " + ", ".join(f"{f} v{self.meta['version'][f]:02d} ({words(self.path(f).read_text())} words)" for f in self.meta["files"]))
        return "\n".join(L)


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = p.add_subparsers(dest="cmd", required=True)
    i = sub.add_parser("init"); i.add_argument("name"); i.add_argument("--files", type=int, default=4); i.add_argument("--changes"); i.add_argument("--seed", type=int, default=7000); i.add_argument("--cap", type=int, default=CAP)
    r = sub.add_parser("run"); r.add_argument("name"); r.add_argument("--games", type=int, default=10); r.add_argument("--effort", default="low"); r.add_argument("--review-effort", default="medium")
    f = sub.add_parser("final"); f.add_argument("name"); f.add_argument("--games", type=int, default=4); f.add_argument("--effort", default="low")
    b = sub.add_parser("baseline"); b.add_argument("name"); b.add_argument("--games", type=int, default=2); b.add_argument("--effort", default="low")
    s = sub.add_parser("show"); s.add_argument("name")
    a = p.parse_args()
    if a.cmd == "init":
        League.init(a.name, a.files, json.loads(Path(a.changes).read_text()) if a.changes else None, a.seed, a.cap)
        print(League(a.name).show())
    elif a.cmd == "run":
        League(a.name).run(a.games, a.effort, a.review_effort)
    elif a.cmd == "final":
        League(a.name).final(a.games, a.effort)
    elif a.cmd == "baseline":
        League(a.name).baseline(a.games, a.effort)
    else:
        print(League(a.name).show())


if __name__ == "__main__":
    main()
