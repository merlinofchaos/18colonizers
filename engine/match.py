"""A match between seats, saved after every decision, so it can stop at any time and go on later.

  python3 engine/match.py new NAME --seats haiku,greedy,greedy,greedy [--seed 1] [--effort low] [--notebooks] [--changes FILE]
  python3 engine/match.py run NAME --calls 40      go on, with at most so many calls of claude, then pause
  python3 engine/match.py show NAME                how it stands, and the tokens used
  python3 engine/match.py prompt NAME              what the next seat would be sent, without sending it
A file called STOP in the match's folder pauses it before the next call.
"""
import argparse
import hashlib
import json
import os
import sys
import time
from collections import Counter
from pathlib import Path

import view
from bots import Greedy
from game import DATA, Game, Illegal
from seats import Claude, Human, Stop, check_login, make_seat

HERE = Path(__file__).resolve().parent
TRIES = 3


def rules_version():
    h = hashlib.sha256()
    for f in [HERE.parent / "rules-draft.md", HERE / "game.py", HERE / "board.py", *sorted(DATA.glob("*.json"))]:
        h.update(f.read_bytes())
    return h.hexdigest()[:12]


def read_lines(path):
    """The records in a file. A last line cut off by a crash was never finished, so it is dropped from the file too."""
    if not path.exists():
        return []
    raw, out, good_to = path.read_bytes(), [], 0
    for line in raw.splitlines(keepends=True):
        try:
            if not line.endswith(b"\n"):
                raise ValueError("cut off")
            out.append(json.loads(line))
        except ValueError:
            if good_to + len(line) < len(raw):
                raise Stop(f"{path} is damaged in the middle") from None
            path.write_bytes(raw[:good_to])
            break
        good_to += len(line)
    return out


class Match:
    def __init__(self, name, root=None, call=None, books=None):
        self.root = Path(root or HERE / "matches") / name
        self.books = Path(books or HERE / "notebooks")
        try:
            self.meta = json.loads((self.root / "match.json").read_text())
        except OSError as e:
            raise Stop(f"there is no match called {name}") from e
        m = self.meta
        self.g = Game(m["players"], m["seed"], m["options"], m["changes"])
        self.version = rules_version()
        self.decisions = read_lines(self.root / "decisions.jsonl")
        if m["rules"] != self.version and self.decisions:
            raise Stop("the rules have changed since this match began, so it can't be replayed")
        self.marks, self.note, self.calls = [0] * m["players"], [""] * m["players"], 0
        self.error, self.tries, self.rejected = "", 0, []
        for d in self.decisions:
            for a in d["actions"]:
                self.g.apply(a)
            self._after(d)
        self.seats = [make_seat(s, m["seed"] * 100 + k, self._notebook(s), **({"call": call} if call else {}), advice=self._advice(k, s))
                      for k, s in enumerate(m["seats"])]
        self.fallback = Greedy(m["seed"])

    @classmethod
    def new(cls, name, seats, seed=1, options=None, changes=None, root=None, **kw):
        d = Path(root or HERE / "matches") / name
        d.mkdir(parents=True, exist_ok=False)
        (d / "match.json").write_text(json.dumps({"players": len(seats), "seed": seed, "seats": seats, "options": options or {},
                                                  "changes": changes or {}, "rules": rules_version()}, indent=1) + "\n")
        return cls(name, root, **kw)

    # ---- a seat's own advice (engine/train.py): copied when the match begins, so a revision can't change a match under way
    def _advice(self, k, spec):
        if not isinstance(spec, dict) or not spec.get("advice"):
            return None
        frozen = self.root / f"advice-{k}.md"
        if not frozen.exists():
            frozen.write_text(Path(spec["advice"]).read_text())
        return frozen.read_text()

    # ---- notebooks
    def _book(self, spec):
        return self.books / (spec["notebook"] + ".json") if isinstance(spec, dict) and spec.get("notebook") else None

    def _notebook(self, spec):
        f = self._book(spec)
        if f is None or not f.exists():
            return None
        d = json.loads(f.read_text())
        # what it said when this match began: a notebook rewritten elsewhere meanwhile must not change a match under way
        frozen = self.root / f"notebook-{spec['notebook']}.json"
        if frozen.exists():
            d = json.loads(frozen.read_text())
        elif not self.decisions:
            frozen.write_text(json.dumps(d))
        else:
            return None
        return {"text": d["text"], "same_rules": d["rules"] == self.version}

    # ---- records
    def _after(self, d):
        self.marks[d["seat"]] = len(self.g.log)
        if d.get("note") is not None and "note" in d:
            self.note[d["seat"]] = d["note"]

    def _append(self, name, rec):
        with open(self.root / name, "a") as f:
            f.write(json.dumps(rec) + "\n")
            f.flush()

    def _status(self, state, **kw):
        """For whoever is watching. It is replaced whole, so they never read half of it."""
        tmp = self.root / "status.tmp"
        tmp.write_text(json.dumps({"state": state, "since": time.time(), "calls": self.calls, "usd": self.spent, **kw}))
        os.replace(tmp, self.root / "status.json")

    def _system(self, text):
        """Keep the base text a call was sent, once for each version of it. Returns its mark."""
        mark = hashlib.sha256(text.encode()).hexdigest()[:10]
        f = self.root / f"system-{mark}.txt"
        if not f.exists():
            f.write_text(text)
        return mark

    # ---- playing
    def automatic(self, q):
        """The only thing that can be done, if that is so: nobody is asked."""
        if q["kind"] == "operate" and self.g.turn["step"] != "buy":
            return None
        acts = self.g.legal()
        if len(acts) != 1:
            return None
        if q["kind"] == "operate" and acts[0]["do"] != "end":
            return None
        return acts[0]

    @staticmethod
    def meant(g, q, a):
        """What an action plainly means where the engine wants it said another way: a list of actions. It never decides anything."""
        if isinstance(a, dict) and isinstance(a.get("do"), str) and a["do"].lstrip().startswith("{"):  # an action written inside its own name
            try:
                b = json.loads(a["do"])
                a = b if isinstance(b, dict) else a
            except ValueError:
                pass
        if q["kind"] != "operate" or not isinstance(a, dict):
            return [a]
        t, c = g.turn, g.co[q["co"]]
        if a.get("do") == "withhold" and t["step"] in ("trade", "sell") and t["sold"] == 0:
            return [{"do": "pay"}]  # nothing was sold, so withholding it and paying it are the same
        if t["step"] == "trade" and not c.harvesters and a.get("do") in ("harvester", "buy_harvester", "end", "give"):
            return [{"do": "pay"}, a]  # without a harvester there is nothing to harvest or pay, so it goes without saying
        return [a]

    def try_plan(self, plan, q):
        """(the actions done, None), or (None, why it can't be). A plan ends when someone else, or another kind of question, is next."""
        def same(x, g):
            return x["seat"], x["kind"], x.get("co"), g.ors_played, g.sr
        t, done = self.g.clone(), []
        for k, a in enumerate(plan):
            now = t.question()
            if now is None or same(now, t) != same(q, self.g) or (done and q["kind"] not in ("operate", "stock", "forced", "discard")):
                break
            for b in self.meant(t, q, a):
                try:
                    t.apply(b)
                    t.check()
                except Illegal as e:
                    return None, f"action {k + 1}, {json.dumps(a)}: {e}"
                done.append(b)
        return (done, None) if done else (None, "the plan is empty")

    def step(self):
        """One decision. Returns False when the game is over."""
        g = self.g
        q = g.question()
        if q is None:
            return False
        seat, rec = self.seats[q["seat"]], {"seat": q["seat"], "kind": q["kind"], "or": g.ors_played, "sr": g.sr}
        a = self.automatic(q)
        if a is not None:
            rec.update(actions=[a], auto=True)
        else:
            error = self.error
            ans, done = {}, None
            while self.tries < TRIES:
                if isinstance(seat, Claude):
                    self._may_call()
                    self._status("asking", seat=q["seat"], kind=q["kind"], co=q.get("co"), tries=self.tries, error=error)
                ans = seat.plan(g.clone(), q, {"news": g.log[self.marks[q["seat"]]:], "note": self.note[q["seat"]], "error": error})
                done, error = (None, ans["bad"]) if ans.get("bad") else self.try_plan(ans["plan"], q)
                if isinstance(seat, Claude):
                    self.calls += 1
                    self.spent += ans["usage"].get("usd") or 0
                    self._append("calls.jsonl", {**rec, "n": len(self.decisions), **ans["usage"], "ok": done is not None, "error": error, "plan": ans["plan"], "why": ans.get("why"),
                                                 "system": self._system(ans["system"]), "prompt": ans["prompt"]})
                if done is not None:
                    break
                if not isinstance(seat, Human):
                    self.tries += 1
                self.rejected.append(f"{len(self.rejected) + 1}. {json.dumps(ans['plan'])}\n   {error}")
                self.error = error = "\n".join(self.rejected)
            if done is None:
                done = [self.fallback.decide(g.clone(), q)]
                rec["fallback"] = self.rejected[-1].split("\n   ", 1)[-1] if self.rejected else error
                ans = {}
            rec.update(actions=done, why=ans.get("why", ""), note=ans.get("note"), tries=self.tries)
            self.error, self.tries, self.rejected = "", 0, []
        if not rec.get("note"):
            rec.pop("note", None)
        self._append("decisions.jsonl", rec)  # first on disk, then in the game: a crash between them replays it
        for x in rec["actions"]:
            g.apply(x)
        self.decisions.append(rec)
        self._after(rec)
        return True

    def _may_call(self):
        if (self.root / "STOP").exists():
            raise Stop("there is a STOP file")
        if self.calls >= self.budget:
            raise Stop(f"{self.budget} calls have been made")
        if self.spent >= self.dollars:
            raise Stop(f"the calls so far are estimated at ${self.spent:.2f}, and the limit is ${self.dollars:.2f}")

    budget, dollars, spent = 0, 1.0, 0.0

    def run(self, budget=0, dollars=1.0):
        """Play until the game ends or something stops it. Says which."""
        self.budget, self.calls, self.dollars, self.spent = budget, 0, dollars, 0.0
        out = "stopped by an error"
        try:
            self._status("playing")
            while self.step():
                pass
            self._review()
            out = "over"
        except Stop as e:
            out = f"paused: {e}"
        finally:
            self._status(out)
        return out

    def _review(self):
        done = {d["seat"] for d in read_lines(self.root / "reviews.jsonl")}
        for k, (spec, seat) in enumerate(zip(self.meta["seats"], self.seats)):
            f = self._book(spec)
            if f is None or k in done:
                continue
            self._may_call()
            mine = [d for d in self.decisions if d["seat"] == k and not d.get("auto")]
            history = "\n".join(f"OR {d['or']} (SR {d['sr']}) {d['kind']}: {json.dumps(d['actions'])} {d.get('why', '')}" for d in mine)[-40000:]
            text, use = seat.review(self.g, k, history, seat.notebook["text"] if seat.notebook else "")
            self.calls += 1
            self.spent += use.get("usd") or 0
            self._append("calls.jsonl", {"seat": k, "kind": "review", **use, "ok": text is not None})
            if text is not None:
                self.books.mkdir(exist_ok=True)
                f.write_text(json.dumps({"rules": self.version, "text": text}, indent=1) + "\n")
            self._append("reviews.jsonl", {"seat": k, "ok": text is not None})

    # ---- telling
    def summary(self):
        g, L = self.g, []
        cs = read_lines(self.root / "calls.jsonl")
        q = g.question()
        L.append("over" if q is None else f"{g.or_name() if g.mode == 'or' else f'SR {g.sr}, after OR {g.ors_played}'}, phase {g.phase_number()}; next: seat {q['seat']}, {q['kind']}")
        L.append("worth: " + ", ".join(f"seat {s} ({self.meta['seats'][s] if isinstance(self.meta['seats'][s], str) else self.meta['seats'][s].get('model')}) ${g.worth(s)}" for s in range(g.n)))
        L.append(f"{len(self.decisions)} decisions, {sum(bool(d.get('auto')) for d in self.decisions)} automatic, {sum('fallback' in d for d in self.decisions)} by the fallback bot")
        if cs:
            tot = Counter()
            for c in cs:
                tot.update({k: c.get(k) or 0 for k in ("input", "cache_write", "cache_read", "output", "ms", "usd")})
            L.append(f"{len(cs)} calls, {sum(not c['ok'] for c in cs)} with an illegal or empty answer, {tot['ms'] / 60000:.1f} minutes. Tokens: "
                     + ", ".join(f"{k} {tot[k]:,}" for k in ("input", "cache_write", "cache_read", "output")) + f". Estimated ${tot['usd']:.3f} at API prices. Models: {sorted({m for c in cs for m in c.get('models') or []})}")
            for kind in sorted({c["kind"] for c in cs}):
                x = [c for c in cs if c["kind"] == kind]
                L.append(f"   {kind}: {len(x)} calls, {sum(c.get('output') or 0 for c in x) // len(x)} output tokens each, {sum(not c['ok'] for c in x)} bad")
            for e, n in Counter(c["error"] for c in cs if c.get("error")).most_common(8):
                L.append(f"   {n}x {e[:150]}")
        return "\n".join(L)


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = p.add_subparsers(dest="cmd", required=True)
    n = sub.add_parser("new")
    n.add_argument("name")
    n.add_argument("--seats", required=True, help="comma-separated: greedy, random, human, or a model (haiku, sonnet, opus)")
    n.add_argument("--seed", type=int, default=1)
    n.add_argument("--effort", default="medium")
    n.add_argument("--notebooks", action="store_true", help="each Claude seat keeps a notebook between games")
    n.add_argument("--changes", help="a JSON file of rule numbers to override for this match, e.g. engine/changes/gold.json")
    for c in ("run", "show", "prompt"):
        s = sub.add_parser(c)
        s.add_argument("name")
        if c == "run":
            s.add_argument("--calls", type=int, default=0, help="the most calls of claude to make now (none unless given)")
            s.add_argument("--dollars", type=float, default=1.0, help="pause when the calls made now are estimated to have cost this much ($1 unless given)")
    a = p.parse_args(argv)
    try:
        if a.cmd == "new":
            bots = ("greedy", "random", "human")
            seats = [s if s in bots else {"model": s, "effort": a.effort, **({"notebook": f"{s}-{k}"} if a.notebooks else {})}
                     for k, s in enumerate(a.seats.split(","))]
            Match.new(a.name, seats, a.seed, changes=json.loads(Path(a.changes).read_text()) if a.changes else None)
            print("made", a.name)
            return
        m = Match(a.name)
        if a.cmd == "show":
            print(m.summary())
        elif a.cmd == "prompt":
            while (q := m.g.question()) and (m.automatic(q) or not isinstance(m.seats[q["seat"]], Claude)):
                if not m.automatic(q):
                    break
                m.g.apply(m.automatic(q))
            s = m.seats[q["seat"]] if q else None
            print((s.system(m.g) + "\n\n=====\n\n" if isinstance(s, Claude) else "") + (Claude.prompt(s if isinstance(s, Claude) else Claude(), m.g, q, {"news": m.g.log[m.marks[q["seat"]]:], "note": m.note[q["seat"]], "error": ""}) if q else "over"))
        else:
            if a.calls and any(isinstance(s, Claude) for s in m.seats):
                check_login()
            print(m.run(a.calls, a.dollars))
            print(m.summary())
    except FileExistsError:
        sys.exit(f"there is already a match called {a.name}")
    except Stop as e:
        sys.exit(str(e))


if __name__ == "__main__":
    main()
