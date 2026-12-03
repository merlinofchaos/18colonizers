"""See a match: step through one that was played, or watch one while it plays.

  python3 engine/replay.py NAME [--open]     writes engine/matches/NAME/replay.html, one page that needs nothing else
  python3 engine/replay.py NAME --watch      serves it on this computer only, and follows the match as it goes on
  python3 engine/replay.py NAME --prompt     prints the base instructions the models in it are given

It replays the saved decisions and calls no model. It only ever reads the match's files: the runner may be writing them. A match
from before a change of the rules is replayed under today's, which the page says; if a decision is no longer legal it stops there."""
import argparse
import http.server
import json
import os
import subprocess
import sys
import threading
from pathlib import Path

import view
from board import GOODS, LEVELS
from game import DATA, Game, Illegal
from match import HERE, rules_version
from seats import Claude, Stop

PAGE = Path(__file__).resolve().parent / "replay.html"


def corner_spots(geo):
    """Where things are drawn: pointy-top hexes of radius 1."""
    half = 3 ** 0.5 / 2
    offsets = ((0, -2), (1, -1), (1, 1), (0, 2), (-1, 1), (-1, -1))
    spots = sorted({(x + a, 3 * y + b) for x, y in geo.hexes for a, b in offsets}, key=lambda c: (c[1], c[0]))
    corners = {name: [round(x * half, 4), y / 2] for name, (x, y) in zip(geo.corners, spots)}
    return corners, [[round(x * half, 4), 1.5 * y] for x, y in geo.hexes]


def bandit_log(g):
    """Every time the bandit was won: [stock round, seat, price, hex, its good, company robbed, good taken, company given it]."""
    out = []
    for e in g.stats:
        if e["kind"] == "robber_won":
            out.append([e["sr"], e["seat"], e["price"], "?", None, None, None, None])
        elif e["kind"] == "robber" and out:
            h = e["hex"]
            out[-1][3:] = [h, GOODS[g.board.tiles[h]] if h is not None else None, e.get("co"), e.get("good"), e.get("to")]
    return out


def snapshot(g):
    q, t = g.question(), g.turn
    return {
        "mode": g.mode, "or": g.ors_played, "sr": g.sr, "in": g.or_in_set, "set": g.set_ors, "phase": g.phase_number(), "color": g.color(),
        "limit": g.limit(), "storage": g.storage(), "bank": g.bank, "broke": g.broke, "colony": g.colonized, "over": g.over, "priority": g.priority,
        "cash": list(g.cash), "worth": [g.worth(s) for s in range(g.n)], "certs": [g.certs(s) for s in range(g.n)],
        "stock": list(g.stock), "recv": [g.sell_price(i) for i in range(5)], "pay": [g.rules.pay[r] for r in g.rung], "left": list(g.left),
        "sites": {c: [v[0], list(v[1])] for c, v in sorted(g.board.sites.items())}, "roads": sorted(g.board.roads),
        "co": {c.id: {"par": c.par, "price": g.price(c.id), "cell": list(c.cell), "rank": c.rank, "pres": c.president, "float": c.floated, "cash": c.cash,
                      "ipo": c.ipo, "pool": c.pool, "goods": list(c.goods), "harv": [g.rules.harvesters[i]["faces"][f] for i, f in c.harvesters],
                      "priv": [g.rules.privates[i]["name"] for i in c.privates], "last": c.last_paid,
                      "markers": len(g.board.markers(c.id)), "shares": list(g.shares[c.id])} for c in g.co.values() if c.par is not None},
        "early": {c: list(v) for c, v in g.shares.items() if g.co[c].par is None and any(v)},
        "order": [c.id for c in g.order()],
        "priv": {str(i): o for i, o in g.private_owner.items()},
        "auc": {"price": list(g.auc["price"]), "bids": [[list(b) for b in x] for x in g.auc["bids"]]} if g.mode == "auction" else None,
        "turn": {"co": t["co"], "step": t["step"], "built": t["built"], "got": list(t["got"]), "sold": t["sold"]} if t else None,
        "robber": g.board.robber, "bribes": [[b[0], b[1]] for b in g.bribes], "bandit": bandit_log(g),
        "next": {"seat": q["seat"], "kind": q["kind"], "co": q.get("co")} if q else None,
    }


def words(g, kind, a):
    """One action in words, before it is done."""
    co = g.turn["co"] if g.turn else None
    n, k = a.get("n", 1), a.get("do")

    def give(b):
        return view.bag([b.get(x, 0) for x in GOODS])
    if kind == "auction":
        i = g.auc["lot"]
        name = g.rules.privates[i]["name"]
        if k != "bid":
            return f"passes on {name}"
        least = g.min_bid(i)
        how = "opens with" if not g.auc["bids"][i] else "raises to" if any(s == g.auc["seat"] for s, _ in g.auc["bids"][i]) else "joins with"
        return f"{how} ${a['bid']} for {name}" + (f" (${a['bid'] - least} over the least)" if a["bid"] > least else "")
    if kind == "stock":
        return {"buy": f"buys {a.get('co')} from the {a.get('from')}", "sell": f"sells {n * 10}% of {a.get('co')}",
                "par": f"starts {a.get('co')} at ${a.get('par')}", "bribe": bribe_words(g, a)}.get(k, "passes")
    if kind == "robber":
        h, was = a.get("hex"), g.board.robber
        name = lambda x: f"hex {x} ({GOODS[g.board.tiles[x]]})" if x is not None else "off the island"
        took = (f" and takes 1 {a['good']} from {a['co']}" + (f", giving it to {a['to']}" if a.get("to") else "")) if a.get("co") else ""
        if h == was:
            return f"leaves the bandit {'on ' if h is not None else ''}{name(h)}" + took
        return (f"moves the bandit from {name(was)} to {name(h)}" if was is not None else f"puts the bandit on {name(h)}") + took
    if kind == "forced":
        return f"sells {n * 10}% of {a['co']} to pay for {g.question()['co']}'s harvester"
    if kind == "discard":
        return f"discards one of {g.question()['co']}'s harvesters"
    if kind == "consent":
        return k + "s" + (f': "{a["say"]}"' if a.get("say") else "")
    if k in ("buy", "sell"):
        i = GOODS.index(a["good"])
        if k == "buy":
            return f"{co} buys {n} {a['good']} at ${g.buy_price(i)}" + (", some of it imported" if 0 < g.stock[i] < n else " (import)" if not g.stock[i] else "")
        return f"{co} sells {n} {a['good']} at ${g.sell_price(i)}" + (" of its harvest" if g.turn["step"] == "sell" else "")
    if k == "deal":
        return f"{co} offers {a['with']}: gives {give(a.get('give', {}))}, takes {give(a.get('take', {}))}, " + (f"pays ${a['pay']}" if a.get("pay", 0) > 0 else f"is paid ${-a['pay']}" if a.get("pay", 0) < 0 else "no money")
    if k in ("pay", "withhold"):
        sold = g.turn["sold"]
        c, paid = g.co[co], g.rules.paid_out(sold) if k == "pay" else 0
        to = g.moved(co, g.rules.steps(paid, g.price(co)))
        move = "enters B and CLOSES" if to[1] < 0 else f"stays ${g.price(co)}" if to == c.cell else f"${g.price(co)} to ${g.rules.cells[to][0]}"
        return (f"{co} withholds ${sold}" if k == "withhold" else f"{co} pays ${paid}" if paid else f"{co} pays nothing") + f": price {move}"
    if k == "harvester":
        return f"{co} buys a {a.get('face') or g.rules.harvesters[g.on_sale()]['faces'][0]}"
    if k == "buy_harvester":
        return f"{co} offers {a['with']} ${a['price']} for a {a['phase']}"
    if k == "use":
        p, o = g.rules.privates[a["private"]], g.private_owner[a["private"]]
        what = give(a["take"]) if "take" in a else a["good"] if "good" in a else a["at"] if isinstance(a.get("at"), str) else " and ".join(a.get("at", []))
        return f"{co} uses {p['name']}" + ("" if o == g.co[co].president else f" of seat {o}") + f": {what}" + (f" for {a['to']}" if a.get("to", co) != co else "")
    simple = {"road": "lays a road at", "village": "builds a village at", "upgrade": "upgrades", "slot": "buys a slot at"}
    if k in simple:
        return f"{co} {simple[k]} {a['at'] if isinstance(a['at'], str) else ' and '.join(a['at'])}"
    return {"give": f"{co} gives up {n} {a.get('good')}", "harvest": f"{co} harvests", "end": f"{co} ends its turn"}.get(k, json.dumps(a))


def bribe_words(g, a):
    """Opening, joining or raising the bidding for the bandit, and against what."""
    s, total = g.question()["seat"], a.get("total")
    mine = g.bribe_of(s)
    rivals = [(n, x) for x, n, _ in g.bribes if x != s]
    top = max(rivals, default=None)
    if mine:
        what = f"raises the bribe for the bandit from ${mine} to ${total}"
    elif not g.bribes:
        what = f"opens the bidding for the bandit at ${total}"
    else:
        what = f"bids ${total} for the bandit"
    return what + (f" (highest of the others: seat {top[1]}, ${top[0]})" if top else "")


def set_off(g, a, stats, kind, bribes=()):
    """What an action brought about besides itself: [seat or None, words], in the order it happened."""
    out = []
    for i, e in enumerate(stats):
        k, co = e["kind"], e.get("co")
        if k == "private":
            out.append([e["seat"], f"gets {g.rules.privates[e['private']]['name']} for ${e['price']}"])
        elif k == "float":
            out.append([None, f"{co} floats with ${10 * e['par']}"])
        elif k == "president":
            out.append([e["new"], f"becomes president of {co}"])
        elif k == "phase":
            lost = ", ".join(f"{n} of {c}'s" if n > 1 else f"{c}'s" for c, n in e["rusted"].items())
            h = next(h for h in g.rules.harvesters if h["phase"] == e["number"])
            out.append([None, f"phase {e['number']} begins" + (f"; the {h['rusts']}s rust: {lost or 'nobody had one'}" if h["rusts"] else "") + ("; the privates stop paying" if h.get("closesPrivates") else "")])
        elif k == "failed":
            out.append([None, f"{co} closes ({e['why']})"])
        elif k == "forced":
            out.append([e["seat"], f"pays ${e['paid']} towards {co}'s harvester"])
        elif k == "robber_won":
            back = [f"seat {s}'s ${n}" for s, n, _ in bribes if s != e["seat"]]
            out.append([e["seat"], f"wins the bandit for ${e['price']}, paid to the bank" + (f"; {' and '.join(back)} come{'s' if len(back) == 1 else ''} back" if back else ", unopposed")])
        elif k == "colonized":
            out.append([None, "the island is fully colonized"])
        elif k == "bank_broke":
            out.append([None, "the bank has broken"])
        elif k == "or_end":
            sent = view.bag(e["exports"])
            moved = [f"{GOODS[j]} ${p} to ${g.sell_price(j)}" for j, p in enumerate(e["prices"]) if p != g.sell_price(j)]
            out.append([None, "end of the round. Exported: " + sent + ". Prices: " + (", ".join(moved) or "none moved")])
    return out


def whole_lines(path):
    """The finished records of a file, which somebody else may be adding to. It is never changed."""
    try:
        raw = path.read_bytes()
    except OSError:
        return []
    return [json.loads(x) for x in raw.split(b"\n")[:-1] if x.strip()]


def diff(old, new):
    return {k: v for k, v in new.items() if old.get(k) != v}


class Replay:
    """A match, played again as far as it has got. update() goes on from there."""

    def __init__(self, root):
        self.root = Path(root)
        try:
            self.meta = json.loads((self.root / "match.json").read_text())
        except OSError as e:
            raise Stop(f"there is no match in {root}") from e
        m = self.meta
        self.g = Game(m["players"], m["seed"], m["options"], m["changes"])
        self.first = self.prev = snapshot(self.g)
        self.steps, self.problem, self.done, self.logged, self.used = [], None, 0, 0, {}
        self.update()

    @staticmethod
    def rejected(c):
        return {"error": c.get("error") or "", "plan": json.dumps(c.get("plan")), "why": c.get("why") or "", "prompt": c.get("prompt", "")}

    def tries(self, d, calls):
        """The answers of this seat rejected before the decision, and what it was sent for the one that counted."""
        s, out, final = d["seat"], [], None
        if d.get("auto"):
            return out, final
        if any("n" in c for c in calls):  # each call says which decision it was for
            here_ = [c for c in calls if c.get("n") == self.done]
            return [self.rejected(c) for c in here_ if not c["ok"]], next((c for c in here_ if c["ok"]), None)
        mine, k = [c for c in calls if c["seat"] == s and c.get("kind") != "review"], self.used.get(s, 0)

        def here(c):
            return (c["kind"], c.get("or"), c.get("sr")) == (d["kind"], d["or"], d["sr"])
        while k < len(mine) and here(mine[k]) and not mine[k]["ok"] and not ("fallback" in d and len(out) == 3):
            out.append(self.rejected(mine[k]))
            k += 1
        if "fallback" not in d and k < len(mine) and here(mine[k]) and mine[k]["ok"]:
            final = mine[k]
            k += 1
        self.used[s] = k
        return out, final

    def update(self):
        """Play what has been added since. Returns how many steps there were before."""
        before = len(self.steps)
        ds = whole_lines(self.root / "decisions.jsonl")
        if len(ds) > self.done and not self.problem:
            calls = whole_lines(self.root / "calls.jsonl")
            for d in ds[self.done:]:
                self._decision(d, calls)
                self.done += 1
                if self.problem:
                    break
        return before

    def _decision(self, d, calls):
        tries, final = self.tries(d, calls)
        head = {"why": d.get("why") or "", "note": d.get("note") or "", "auto": bool(d.get("auto")), "fallback": d.get("fallback") or "", "tries": tries,
                "prompt": (final or {}).get("prompt", ""), "system": (final or {}).get("system", ""), "out": (final or {}).get("output"), "ms": (final or {}).get("ms")}
        for k, a in enumerate(d["actions"]):
            try:
                w, n, pre = words(self.g, d["kind"], a), len(self.g.stats), [list(b) for b in self.g.bribes]
                self.g.apply(a)
            except (Illegal, KeyError, ValueError, TypeError, AttributeError, IndexError) as e:
                self.problem = f"Decision {self.done + 1} can't be replayed under today's rules: {json.dumps(a)}: {e}"
                return
            now = snapshot(self.g)
            self.steps.append({"d": self.done, "seat": d["seat"], "kind": d["kind"], **(head if k == 0 else {}), "say": w, "also": set_off(self.g, a, self.g.stats[n:], d["kind"], pre), "log": self.g.log[self.logged:],
                               "ch": diff(self.prev, now), "offer": a.get("say", "") if a.get("do") in ("deal", "use", "buy_harvester") else ""})
            self.prev, self.logged = now, len(self.g.log)

    def status(self):
        try:
            return json.loads((self.root / "status.json").read_text())
        except (OSError, ValueError):
            return {}

    def systems(self):
        """Every version of the base text that was sent, by its mark."""
        return {f.stem[7:]: f.read_text() for f in sorted(self.root.glob("system-*.txt"))}

    def base(self):
        """What the models would be sent as their base text now."""
        return Claude().system(Game(self.meta["players"], self.meta["seed"], self.meta["options"], self.meta["changes"]))

    def data(self):
        m, g = self.meta, self.g
        corners, hexes = corner_spots(g.rules.geo)
        books = {}
        for k, s in enumerate(m["seats"]):
            f = HERE / "notebooks" / f"{s['notebook']}.json" if isinstance(s, dict) and s.get("notebook") else None
            if f is not None and f.exists():
                books[k] = json.loads(f.read_text())["text"]
        return {"name": self.root.name, "seats": [s if isinstance(s, str) else f"{s.get('model')} {s.get('effort', '')}".strip() for s in m["seats"]],
                "goals": [s.get("goal", "") if isinstance(s, dict) else "" for s in m["seats"]],
                "companies": {c["id"]: {"name": c["name"], "color": c["color"], "ink": c["ink"]} for c in json.loads((DATA / "companies.json").read_text())["companies"]},
                "goods": [{"name": x["name"], "color": x["color"]} for x in json.loads((DATA / "goods.json").read_text())["goods"]],
                "levels": LEVELS, "corners": corners, "hexes": hexes, "tiles": g.board.tiles,
                "cells": [[r, c, v, y, (r, c) == g.rules.par_cell.get(v)] for (r, c), (v, y) in g.rules.cells.items()],
                "harvesters": [{"faces": "/".join(h["faces"]), "price": h["price"], "unlimited": bool(h.get("unlimited"))} for h in g.rules.harvesters],
                "bank": g.rules.bank, "privates": [p["name"] for p in g.rules.privates], "banditOn": bool(g.opt.get("robber")), "caps": [c["from"] for c in g.rules.ceilings], "first": self.first, "steps": self.steps, "problem": self.problem, "books": books,
                "older": m["rules"] != rules_version() and bool(self.steps), "status": self.status(), "systems": self.systems(), "base": self.base(), "live": False}


def page(data):
    """The page with its data inside. Nothing an agent wrote can end the script it sits in."""
    text = json.dumps(data, separators=(",", ":")).replace("<", "\\u003c").replace("\u2028", "\\u2028").replace("\u2029", "\\u2029")
    return PAGE.read_text().replace("/*DATA*/null", text, 1)


def write(root):
    r = Replay(root)
    out = Path(root) / "replay.html"
    tmp = out.with_suffix(".tmp")
    tmp.write_text(page(r.data()))
    os.replace(tmp, out)
    return out, r


def server(root, port=0):
    """Only this computer can reach it, and it can only be asked for the page and for what is new."""
    r, lock = Replay(root), threading.Lock()

    class Handler(http.server.BaseHTTPRequestHandler):
        def do_GET(self):
            host = (self.headers.get("Host") or "").rsplit(":", 1)[0]
            path, _, query = self.path.partition("?")
            if host not in ("127.0.0.1", "localhost"):  # a page elsewhere whose name was pointed here
                self.send_error(403)
                return
            with lock:
                r.update()
                if path == "/":
                    body, kind = page({**r.data(), "live": True}), "text/html"
                elif path == "/new" and query.isdigit():
                    body, kind = json.dumps({"steps": r.steps[int(query):], "status": r.status(), "problem": r.problem, "systems": r.systems()}), "application/json"
                else:
                    self.send_error(404)
                    return
            raw = body.encode()
            self.send_response(200)
            self.send_header("Content-Type", kind + "; charset=utf-8")
            self.send_header("Content-Length", str(len(raw)))
            self.send_header("Cache-Control", "no-store")
            self.end_headers()
            self.wfile.write(raw)

        def log_message(self, *a):
            pass

    return http.server.ThreadingHTTPServer(("127.0.0.1", port), Handler)


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("name")
    p.add_argument("--open", action="store_true", help="open it in the browser")
    p.add_argument("--watch", action="store_true", help="follow the match while it plays, until Ctrl-C")
    p.add_argument("--prompt", action="store_true", help="print the base instructions and rules the models are given")
    p.add_argument("--port", type=int, default=8118)
    a = p.parse_args(argv)
    root = HERE / "matches" / a.name
    try:
        if a.prompt:
            print(Replay(root).base())
        elif a.watch:
            s = server(root, a.port)
            url = f"http://127.0.0.1:{s.server_address[1]}/"
            print(f"watching {a.name} at {url} (Ctrl-C to stop)", flush=True)
            if a.open:
                subprocess.run(["open", url], check=False)
            try:
                s.serve_forever()
            except KeyboardInterrupt:
                pass
        else:
            out, r = write(root)
            print(f"{out}  ({len(r.steps)} steps, {out.stat().st_size / 1e6:.1f} MB)" + (f"\n{r.problem}" if r.problem else ""))
            if a.open:
                subprocess.run(["open", str(out)], check=False)
    except (Stop, OSError) as e:
        sys.exit(str(e))


if __name__ == "__main__":
    main()
