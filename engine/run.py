"""Play many games of simple bots and report the playtest sheet's numbers. python3 engine/run.py [games] [players]

Compare rules by adding cases: each is (name, options, changes, knobs for every Greedy seat)."""
import statistics as st
import sys
from collections import Counter
from concurrent.futures import ProcessPoolExecutor

from bots import Greedy, play
from game import Game, Rules

NO_LIMIT = {"pieces": [None, None, None]}
CASES = [
    ("one road a build, no limit on towns and cities (as it was)", {"roads_per_build": 1}, NO_LIMIT, {}),
    ("two roads, no limit", {}, NO_LIMIT, {}),
    ("as drafted: two roads, 6 towns, 3 cities", {}, {}, {}),
    ("two roads, 8 towns, 4 cities", {}, {"pieces": [None, 8, 4]}, {}),
]


def one(job):
    name, options, changes, knobs, players, seed = job
    g = Game(players, seed, options, changes)
    play(g, [Greedy(seed * 10 + k, **knobs) for k in range(players)])
    e, r = g.stats, {}
    first = lambda f: next((s["or"] for s in e if f(s)), None)
    r["ORs"], r["stopped"] = g.ors_played, g.stopped
    for n in (2, 3, 4, 5, 6, 8):
        r[f"phase {n}"] = first(lambda s: s["kind"] == "phase" and s["number"] == n)
    r["companies in OR 1"] = next((s["companies"] for s in e if s["kind"] == "or_end"), 0)
    r["floats"] = sum(s["kind"] == "float" for s in e)
    fails = Counter(s["why"] for s in e if s["kind"] == "failed")
    for w in ("no harvester", "share price"):
        r["failed: " + w] = fails[w]
    r["forced purchases"] = sum(s["kind"] == "forced" for s in e)
    r["imports"] = sum(s["n"] for s in e if s["kind"] == "import")
    r["goods given up"] = sum(s["n"] for s in e if s["kind"] == "gave_up")
    r["withheld"] = sum(s.get("withheld", False) for s in e if s["kind"] == "dividend")
    for k in (5, 8, 12):
        seen = [s for s in e if s["kind"] == "build" and s["or"] <= k]
        r[f"settlements by OR {k}"] = sum(s["what"] in ("home", "village") for s in seen)
        r[f"roads by OR {k}"] = sum(len(s["at"].split("+")) for s in seen if "road" in s["what"])
    s = list(g.board.sites.values())
    for k, what in enumerate(("villages", "towns", "cities")):
        r[what + " at the end"] = sum(x[0] == k for x in s)
    r["slots at the end"], r["open slots at the end"] = sum(x[0] + 1 for x in s), sum(x[0] + 1 - len(x[1]) for x in s)
    second = {}
    for s in e:
        if s["kind"] == "build" and s["what"] == "village":
            second.setdefault(s["co"], s["or"])
    r["first second village, OR"] = min(second.values()) if second else None
    ends = [s for s in e if s["kind"] == "or_end"]
    for c in ("yellow", "green", "brown"):
        r[f"exported in {c}"] = sum(sum(s["exports"]) for s in ends if s["color"] == c)
    homes = [s for s in e if s["kind"] == "build" and s["what"] == "home" and s["or"] == 1]
    spent = Counter()
    for s in e:
        if s["or"] == 1 and s["kind"] == "import":
            spent[s["co"]] += s["n"]
    r["OR 1 companies that imported"] = sum(1 for h in homes if spent[h["co"]])
    r["hexes of OR 1 homes"] = st.mean(len(g.rules.geo.touch[s["at"]]) for s in homes) if homes else None
    r["1s bought in OR 1"] = sum(s["kind"] == "harvester" and s["or"] == 1 and s["number"] == 1 for s in e)
    r["prices at 10 or 40, %"] = 100 * st.mean(p in (10, 40) for s in ends for p in s["prices"])
    for gi, gn in ((0, "brick"), (4, "gold")):
        r[f"{gn}: mean price"] = st.mean(s["prices"][gi] for s in ends) if ends else None
        r[f"{gn}: mean price, ORs 1-4"] = st.mean([s["prices"][gi] for s in ends[:4]]) if ends else None
        r[f"{gn}: imported"] = sum(s["n"] for s in e if s["kind"] == "import" and s["good"] == gi)
        for lo, hi in ((1, 4), (5, 8), (9, 12), (13, 99)):
            r[f"{gn}: imported in ORs {lo}-{hi}"] = sum(s["n"] for s in e if s["kind"] == "import" and s["good"] == gi and lo <= s["or"] <= hi)
        r[f"{gn}: harvested"] = sum(s["got"][gi] for s in e if s["kind"] == "harvest")
    w = sorted(g.worth(s) for s in range(players))
    r["winner's lead, %"] = 100 * (w[-1] - w[-2]) / max(1, w[-1])
    r["winner's worth"] = w[-1]
    return name, r


def main(games=60, players=4, cases=CASES):
    jobs = [(n, o, c, k, players, s) for n, o, c, k in cases for s in range(games)]
    res = {}
    with ProcessPoolExecutor() as ex:
        for name, r in ex.map(one, jobs, chunksize=2):
            res.setdefault(name, []).append(r)
    keys = [k for k in res[cases[0][0]][0] if not k.startswith("_") and k != "stopped"]
    print(f"{games} games of {players} Greedy bots each, the same islands in every column. Mean (and % of games that got there, if not all)\n")
    for i, (n, *_) in enumerate(cases):
        print(f"  [{i}] {n}" + (f"   ({sum(x['stopped'] for x in res[n])} stopped at the cap)" if any(x["stopped"] for x in res[n]) else ""))
    print("\n" + " " * 38 + "".join(f"{'[' + str(i) + ']':>11}" for i in range(len(cases))))
    for k in keys:
        row = ""
        for n, *_ in cases:
            xs = [x[k] for x in res[n] if x[k] is not None]
            row += f"{st.mean(xs):7.1f}" + (f"{100 * len(xs) // len(res[n]):3}%" if len(xs) < len(res[n]) else "    ") if xs else f"{'never':>11}"
        print(f"{k:38}{row}")


if __name__ == "__main__":
    main(*[int(x) for x in sys.argv[1:3]])
