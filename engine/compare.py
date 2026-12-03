"""Compare finished matches on the economy: prices, imports, harvests, building, payouts, worth.

  python3 engine/compare.py gold1,gold2 opus11,opus12,opus13,opus14,opus15,opus18

Each argument is a group of matches (comma-separated names in engine/matches); the table shows each group's mean.
Every match is replayed with the code as it is now, under the changes it was made with.
"""
import json
import statistics as st
import sys
from pathlib import Path

import replay
from board import GOODS

HERE = Path(__file__).resolve().parent
STAGES = ((1, 4), (5, 8), (9, 12), (13, 99))


def measure(name):
    g = replay.Replay(HERE / "matches" / name).g
    e, r = g.stats, {}
    ends = [s for s in e if s["kind"] == "or_end"]
    r["ORs"] = g.ors_played
    for n in (3, 5, 8):
        r[f"phase {n} in OR"] = next((s["or"] for s in e if s["kind"] == "phase" and s["number"] == n), None)
    for gi, gn in enumerate(GOODS):
        for lo, hi in STAGES[:3]:
            ps = [s["prices"][gi] for s in ends if lo <= s["or"] <= hi]
            r[f"{gn}: sell price, ORs {lo}-{hi}"] = st.mean(ps) if ps else None
        r[f"{gn}: harvested"] = sum(s["got"][gi] for s in e if s["kind"] == "harvest")
        for lo, hi in STAGES:
            r[f"{gn}: imported, ORs {lo}-{hi}"] = sum(s["n"] for s in e if s["kind"] == "import" and s["good"] == gi and lo <= s["or"] <= hi)
    builds = [s for s in e if s["kind"] == "build"]
    for k in (4, 8, 12):
        r[f"settlements by OR {k}"] = sum(s["what"] in ("home", "village") for s in builds if s["or"] <= k)
        r[f"roads by OR {k}"] = sum(len(s["at"].split("+")) for s in builds if "road" in s["what"] and s["or"] <= k)
    sites = list(g.board.sites.values())
    r["towns at the end"] = sum(x[0] == 1 for x in sites)
    r["cities at the end"] = sum(x[0] == 2 for x in sites)
    divs = [s for s in e if s["kind"] == "dividend"]
    r["payouts"] = len(divs)
    r["withheld, %"] = 100 * st.mean(s["withheld"] for s in divs) if divs else None
    r["mean payout"] = st.mean(s["paid"] for s in divs) if divs else None
    early = [s["paid"] for s in divs if s["or"] <= 4]
    r["mean payout, ORs 1-4"] = st.mean(early) if early else None
    r["biggest payout"] = max((s["paid"] for s in divs), default=None)
    r["companies closed"] = sum(s["kind"] == "failed" for s in e)
    w = sorted(g.worth(s) for s in range(g.n))
    r["winner's worth"], r["last's worth"] = w[-1], w[0]
    return r


def main(groups):
    res = [[measure(n) for n in grp.split(",")] for grp in groups]
    keys = list(res[0][0])
    print("Means over each group's matches:")
    for i, grp in enumerate(groups):
        print(f"  [{i}] {grp}")
    print("\n" + " " * 34 + "".join(f"{'[' + str(i) + ']':>10}" for i in range(len(groups))))
    for k in keys:
        row = ""
        for grp in res:
            xs = [m[k] for m in grp if m[k] is not None]
            row += f"{st.mean(xs):10.1f}" if xs else f"{'-':>10}"
        print(f"{k:34}{row}")


if __name__ == "__main__":
    main(sys.argv[1:] or ["gold1,gold2", "opus11,opus12,opus13,opus14,opus15,opus18"])
