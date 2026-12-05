"""The engine against the rules draft and against the cases the Tabletop Simulator mod is tested with. python3 engine/test_engine.py"""
import itertools
import random
import sys

from board import GOODS, Board, edge
import view
from bots import Greedy, Mixed, Random, play
from game import Game, Illegal, Rules, replay

R = Rules()
DATA_1 = dict(R.harvesters[0])  # as it is in the data
R.harvesters[0].update(price=80, count=6)  # these tests are about the rules: their sums don't change when the 1s' price does
N = 0


def eq(a, b, what):
    global N
    N += 1
    assert a == b, f"{what}: got {a!r}, wanted {b!r}"


def refuse(g, a, part):
    global N
    N += 1
    try:
        g.apply(a)
    except Illegal as e:
        assert part in str(e), f"{a}: refused because {e}, wanted {part}"
        return
    raise AssertionError(f"{a} should be refused: {part}")


def do(g, *acts):
    for a in acts:
        g.apply(a)
        g.check()


BUY, PASS, END, PAY = {"do": "buy"}, {"do": "pass"}, {"do": "end"}, {"do": "pay"}


def buy(good, n=1):
    return {"do": "buy", "good": good, "n": n}


def started(companies=(("TW", 80),), seed=1, home=True, cash=None, **opt):
    """An operating round with these companies, 60% held by the seat with their number; no privates, flat $20 prices, 5 of each."""
    g = Game(4, seed, opt, rules=R)
    g.auc["sold"] = [True] * 7
    for i in range(7):
        g.private_owner[i] = "closed"
    g.rung, g.stock = [2] * 5, [5] * 5
    g.mode = "sr"
    g._start_sr()
    for s, (cid, par) in enumerate(companies):
        c = g.co[cid]
        g.cash[s] += 6 * par
        g.bank -= 6 * par
        g.from_bank(seat=s, n=-6 * par)
        c.par, c.president, c.ipo = par, s, 4
        g.shares[cid][s] = 6
        g.place_token(cid, R.par_cell[par])
        g._after_trade(cid)
    if home:
        free = [c for c in R.geo.coast if len(R.geo.touch[c]) == 2]
        for cid, _ in companies:
            at = next(c for c in free if g.board.free_corner(c))
            g.board.sites[at] = [0, [cid]]
    if cash is not None:
        for cid, _ in companies:
            g.from_bank(cid=cid, n=cash - g.co[cid].cash)
    do(g, PASS, PASS, PASS, PASS)
    eq(g.mode, "or", "operating")
    return g


def t_numbers():
    eq((DATA_1["price"], DATA_1["count"]), (40, 8), "eight 1s at $40")
    eq(min(R.par_cell), 65, "the least par")
    eq(Rules().harvesters[0]["price"], 40, "and the data is untouched")


def t_geometry():
    eq(len(R.geo.corners), 54, "corners")
    eq(len(R.geo.edges), 72, "edges")
    eq(len(R.geo.coast), 30, "coast corners")
    eq(sorted(len(t) for t in R.geo.touch.values()).count(2), 12, "touching two")
    eq(len(R.cells), 126, "stock market cells, as on the mod's board")
    eq(sorted(v for v, y in R.cells.values() if y), [10, 20, 20, 30, 30, 30] + [40] * 4 + [45] * 4 + [50] * 4, "yellow: everything that was 1889's yellow or orange")


def t_stock_market():
    from pathlib import Path
    draft = (Path(__file__).parent.parent / "rules-draft.md").read_text()
    drawn = [[int(w.rstrip("py")) for w in line.replace("B", " ").split()] for line in draft.split("enters **B** closes.")[1].split("```")[1].strip("\n").split("\n")]
    eq(drawn, [[R.cells[(r, k)][0] for k in range(20) if (r, k) in R.cells] for r in range(13)], "the draft draws the market the engine plays")
    # cases from test-panel.lua and test-market.lua
    c = lambda r, k: (r, k)
    eq([R.cells[c(r, 14)][0] for r in range(4)], [450, 390, 350, 315], "the right-hand column")
    eq(R.moved(c(0, 14), 1), c(0, 14), "top right stays")
    eq(R.moved(c(4, 11), 1), c(3, 11), "right edge goes up")
    eq(R.moved(c(4, 11), 2), c(3, 12), "and then right")
    eq(R.moved(c(0, 0), -1), c(1, 0), "left edge goes down")
    eq(R.moved(c(7, 0), -1), c(7, -1), "left of $50 is bankrupt")
    # caps: V village 0, T town 1, C city 2. The first price a company with these can't enter
    for lv, want in (([], 110), ([0, 0, 0, 0], 110), ([1], 140), ([1, 1], 200), ([1, 1, 1, 1], 200), ([2], 140), ([2, 0, 0], 140), ([2, 1], 200), ([1, 2], 200), ([2, 2], 200),
                     ([2, 1, 0], 200), ([2, 1, 1], 350), ([2, 2, 1], 350), ([2, 1, 1, 1], 350), ([2, 2, 0, 0], 200), ([2, 2, 1, 0], None), ([2, 2, 2, 0], None),
                     ([2, 2, 2, 2], None), ([2, 2, 1, 1], None), ([2, 2, 2], 350)):
        got = R.ceiling(lv)
        eq(got and got["from"], want, f"the cap with {lv}")
    top = c(2, 3)                                        # $100, in the par row: 110, 125, 140 follow
    for lv, steps, want in (([], 1, 100), ([], 2, 100), ([1], 1, 110), ([1], 2, 125)):
        eq(R.cells[R.moved(top, steps, lv)][0], want, f"{steps} from $100 with {lv}")
    eq(R.cells[R.moved(c(2, 5), 2, [1])][0], 125, "a double that can take no step")
    eq(R.cells[R.moved(c(2, 4), 2, [1])][0], 125, "and one that can take one")
    eq(R.moved(c(4, 11), 1, [2, 1]), c(4, 11), "up at the right edge is capped too")
    eq(R.moved(c(4, 11), 1, [2, 1, 1]), c(3, 11), "and allowed")
    eq(R.moved(c(2, 9), -1, []), c(2, 8), "a cap never stops a fall, or forces one")
    eq(R.moved(c(2, 9), 0, []), c(2, 9), "a price over the cap stays")
    old = Rules({"ceilings": []})
    eq(old.moved(c(2, 12), 2, []), c(2, 14), "the caps can be left out")
    # in a game: a payout, a sold-out company, and another's town
    g = started((("TW", 100),))
    tw = g.co["TW"]
    site = g.board.markers("TW")[0]
    for level, want in ((0, 100), (1, 110)):
        g.board.sites[site][0] = level
        tw.cell = c(2, 3)
        eq(R.cells[g.moved("TW", 1)][0], want, f"by its own level {level}")
    g.board.sites[site][0] = 0
    g.turn["step"], g.turn["sold"] = "sell", 200
    g._dividend("TW", False)
    eq(g.price("TW"), 100, "a payout of twice the price is held")
    for level, want in ((0, 100), (1, 110)):
        g = started((("TW", 100),))
        tw = g.co["TW"]
        g.board.sites[g.board.markers("TW")[0]][0] = level
        tw.cell, tw.ipo, tw.pool = c(2, 3), 0, 0
        g._end_sr()
        eq(g.price("TW"), want, f"sold out with level {level}")
    for paid, price, want in ((0, 80, -1), (1, 80, 0), (79, 80, 0), (80, 80, 1), (159, 80, 1), (160, 80, 2)):
        eq(R.steps(paid, price), want, f"paid {paid} at {price}")
    for sold, paid in ((157, 150), (150, 150), (9, 0), (75, 70)):
        eq(R.paid_out(sold), paid, "round tens")


def t_exports():
    # (phase number, stock, price) -> (stock, price), from test-market.lua
    for ph, n, p, n2, p2 in ((1, 5, 25, 5, 25), (1, 5, 20, 4, 20), (1, 5, 10, 3, 10), (1, 3, 15, 2, 20), (3, 10, 20, 7, 20), (3, 11, 20, 8, 15), (2, 10, 20, 9, 15),
                             (4, 9, 25, 9, 20), (5, 4, 25, 0, 35), (8, 18, 10, 0, 20), (8, 30, 10, 5, 10), (5, 18, 20, 6, 20), (5, 40, 30, 40, 20), (1, 0, 40, 0, 40), (1, 20, 10, 18, 10),
                             (1, 0, 25, 0, 35), (1, 1, 25, 1, 30), (1, 2, 25, 2, 30), (1, 3, 25, 3, 25), (1, 7, 25, 7, 25), (1, 8, 25, 8, 20), (1, 14, 25, 14, 20), (1, 15, 25, 15, 15),
                             (1, 15, 30, 15, 20), (1, 0, 35, 0, 40), (4, 30, 25, 30, 15), (1, 40, 25, 40, 15)):
        g = started()
        g.phase = [h["phase"] for h in R.harvesters].index(ph)
        g.stock[0], g.rung[0] = n, R.receive.index(p)
        g._end_or()
        eq((g.stock[0], g.sell_price(0)), (n2, p2), f"phase {ph}, {n} at {p}")


def t_harvest_solver():
    """Against trying everything, on random boards."""
    rnd, names = random.Random(5), list(R.geo.corners)
    tiles = [i for i, k in enumerate(R.tiles) for _ in range(k)]
    for _ in range(150):
        rnd.shuffle(tiles)
        b = Board(R.geo, tiles)
        for c in rnd.sample(names, 40):
            if b.free_corner(c) and len(b.markers("TW")) < 2:
                b.sites[c] = [rnd.randrange(3), ["TW"]]
        b.roads = set(R.geo.edges) if rnd.random() < .7 else set()
        hs = [rnd.choice([(1, 0), (1, 1), (2, 0), (2, 1), (2, 2)]) for _ in range(rnd.choice([1, 2]))]
        w = [rnd.choice((10, 15, 20, 25, 30)) for _ in range(5)]
        for must in (True, False):
            plan = b.best_harvest("TW", hs, w, must)
            why, got = b.check_harvest("TW", hs, plan, must)
            eq(why, None, "the solver's answer is legal")
            mine = sum(x * y for x, y in zip(got, w))
            eq(mine, brute(b, hs, w, must), f"and the best ({hs}, must {must})")


def brute(b, hs, w, must):
    sites = b.markers("TW")
    where = {c: k for k, comp in enumerate(b.components("TW")) for c in comp}
    val = lambda h: w[b.tiles[h]]

    def go(i, worked):
        if i == len(hs):
            return 0
        x, y = hs[i]
        best = go(i + 1, worked)
        for k in range(1, min(x, len(sites)) + 1):
            for cs in itertools.combinations(sites, k):
                if len({where[c] for c in cs}) > 1:
                    continue
                options = []
                for c in cs:
                    free = [h for h in R.geo.touch[c] if (c, h) not in worked]
                    options.append([s for n in range(1 if must else 0, len(free) + 1) for s in itertools.combinations(free, n)])
                for pick in itertools.product(*options):
                    if sum(max(0, len(s) - 1) for s in pick) > y:
                        continue
                    v = sum(val(h) for s in pick for h in s)
                    v += sum(b.sites[c][0] * max(val(h) for h in (s or R.geo.touch[c])) for c, s in zip(cs, pick))
                    best = max(best, v + go(i + 1, worked | {(c, h) for c, s in zip(cs, pick) for h in s}))
        return best
    return go(0, frozenset())


def t_where_to_live():
    from board import growth, home_value, scarcity, site_value
    import bots
    eq([round(x, 2) for x in scarcity((0,) * 3 + (1,) * 4 + (2,) * 5 + (3,) * 4 + (4,) * 3)], [1.27, 0.95, 0.76, 0.95, 1.27], "brick and iron are rare, gold is common")
    p = [R.receive[R.receive.index(x)] for x in R.start]
    for seed in range(60):
        g = started(seed=seed, home=False)
        b = g.board
        at = bots.Greedy(seed).pick_home(g, g.village_sites("TW"))
        eq(len(R.geo.touch[at]), 2, "the bots settle on two hexes when they can")
        c, d = R.geo.coast[0], next(x for x in R.geo.coast if len(R.geo.touch[x]) == 2)
        for x in growth(b, d):
            eq(x not in R.geo.adj[d] and any(x in R.geo.adj[y] for y in R.geo.adj[d]), True, "two roads away")
        b.sites[growth(b, d)[0]] = [0, ["CC"]]
        eq(growth(b, d)[0] in b.sites, False, "a taken corner is no room to grow")
    g = started(seed=3, home=False)
    by = lambda prices: {x: site_value(g.board, c, prices) for c in R.geo.coast for x in [g.board.goods_at(c)] if len(x) == 1}
    v = by([20] * 5)
    for x in v:
        for y in v:
            eq(v[x] > v[y], g.board.tiles.count(x[0]) < g.board.tiles.count(y[0]), f"at the same price the rarer is worth more ({x}, {y})")
    k = next(iter(v))
    dear = by([40 if i == k[0] else 20 for i in range(5)])
    eq((dear[k], [dear[x] for x in v if x != k]), (2 * v[k], [v[x] for x in v if x != k]), "and at twice the price, twice as much")
    b = Board(R.geo, [0, 1, 2, 3, 4] * 3 + [2] * 4)
    two = [x for x in R.geo.coast if len(R.geo.touch[x]) == 2]
    a, z = max(two, key=lambda x: site_value(b, x, p)), min(two, key=lambda x: site_value(b, x, p))
    assert 2 not in b.goods_at(a), "rare, dear goods before common, cheap ones"
    assert set(b.goods_at(z)) <= {2} or 2 in b.goods_at(z)
    for x in two:
        for y in R.geo.coast:
            if len(R.geo.touch[y]) == 1 and set(b.goods_at(y)) <= set(b.goods_at(x)):
                assert site_value(b, x, p) > site_value(b, y, p), "more hexes of the same goods are better"


def t_auction():
    bid = lambda n: {"do": "bid", "bid": n}
    g = Game(4, 3, rules=R)
    a = g.auc["seat"]
    seat = lambda: (g.question()["seat"] - a) % 4
    eq([p["face"] for p in R.privates], [3 * p["pays"] for p in R.privates], "three times what it pays")
    eq([p["pays"] for p in R.privates], [5, 10, 10, 15, 20, 25, 30], "seven of them")
    refuse(g, bid(14), "least bid is $15")
    refuse(g, bid(601), "you have $600")
    refuse(g, {"do": "bid", "bid": 30, "private": 1}, "only Windfall is being auctioned")
    do(g, bid(15))
    refuse(g, bid(19), "least bid is $20")
    do(g, bid(20), PASS, PASS)
    eq((seat(), g.auc["out"]), (0, [(a + 2) % 4, (a + 3) % 4]), "round the table to those still in it")
    do(g, bid(30))
    eq(seat(), 1, "back and forth")
    do(g, PASS)
    eq((g.private_owner[0], g.cash[a], seat(), g.auc["out"], g.auc["lot"]), (a, 570, 1, [], 1), "the last one left pays its own bid, and the second player opens the next")
    do(g, PASS, PASS, PASS)
    eq((seat(), g.private_owner[1]), (0, None), "three passes and no bid: the last is still asked")
    do(g, bid(30))
    eq((g.private_owner[1], seat()), (a, 2), "and takes it alone, at once")
    do(g, *[PASS] * 4)
    eq((g.auc["price"][2], g.private_owner[2], seat()), (25, None, 2), "nobody bids: cheaper, with the same player first")
    do(g, *[PASS] * 20)
    eq((g.private_owner[2], g.cash[(a + 2) % 4], seat()), ((a + 2) % 4, 600, 3), "at $0 the opener takes it")
    for k in range(4):
        do(g, bid(g.min_bid(3 + k)), PASS, PASS, PASS)
    eq(([g.private_owner[i] for i in (3, 4, 5, 6)], g.mode), ([(a + k) % 4 for k in (3, 0, 1, 2)], "sr"), "each opener gets its own, and the stock round begins")
    # then players change seats by cash, least first, and the least cash has priority (as in 1880)
    eq([g.cash[s] for s in g.seating], sorted(g.cash), "reseated in order of cash, least first")
    eq((g.priority, g.question()["seat"]), (g.seating[0],) * 2, "the least cash has priority and the first turn")
    eq(g.next_seat(g.seating[0]), g.seating[1], "and the turn goes to the left in the new seating")
    # equal cash keeps the order the players sat in, counting from the first bidder on the first private
    h = Game(4, 5, {}, rules=R)
    h.cash, h.auc["first"] = [500, 500, 400, 500], 2
    h._reseat()
    eq(h.seating, [2, 3, 0, 1], "least first; the three on $500 in their old order from seat 2: 3, 0, 1")
    eq(sum(g.cash), 2400 - 30 - 30 - 45 - 60 - 75 - 90, "all paid")
    g = Game(4, 3, rules=R)
    a = g.auc["seat"]
    do(g, bid(15), PASS, bid(20), PASS, bid(25))
    eq(g.question()["seat"], (a + 2) % 4, "whoever passed isn't asked again")
    h = Game(4, 3, rules=R)
    h.cash[h.auc["seat"]] = 10
    eq(h.legal(), [PASS], "who can't pay can only pass")


def t_stock_round():
    g = started((("TW", 80), ("CC", 70)))
    do_turns(g)
    eq(g.sr, 2, "second stock round")
    g.srs["seat"] = 0
    refuse(g, {"do": "buy", "co": "TW", "from": "ipo"}, "60%")
    refuse(g, {"do": "sell", "co": "TW", "n": 6}, "at most 4")
    cash, p = g.cash[0], g.price("TW")
    do(g, {"do": "sell", "co": "TW", "n": 3})
    eq(g.cash[0], cash + 3 * p, "all at the old price")
    eq(g.co["TW"].pool, 3, "in the pool")
    do(g, {"do": "buy", "co": "CC", "from": "ipo"})
    eq(g.question()["seat"], 1, "buying ends the turn")
    eq(g.shares["TW"], [3, 0, 0, 0], "still president with 30%")
    for s in (1, 2, 3):
        do(g, {"do": "buy", "co": "TW", "from": "pool"} if s < 3 else PASS)
    do(g, PASS)
    do(g, {"do": "buy", "co": "TW", "from": "ipo"}, {"do": "buy", "co": "TW", "from": "ipo"} )
    eq(g.shares["TW"], [3, 2, 2, 0], "others hold 20%")
    g.srs["seat"] = 0
    do(g, {"do": "sell", "co": "TW", "n": 3})
    refuse(g, {"do": "buy", "co": "TW", "from": "ipo"}, "you sold it this round")
    eq(g.co["TW"].president, 1, "the presidency goes to the next in turn with the most")
    g = Game(4, 1, rules=R)
    g.mode = "sr"
    g._start_sr()
    s = g.question()["seat"]
    do(g, {"do": "par", "co": "HH", "par": 100})
    g.srs["seat"] = s
    refuse(g, {"do": "sell", "co": "HH", "n": 1}, "first stock round")
    g = started()
    g.shares["TW"] = [6, 4, 0, 0]
    g.co["TW"].ipo = 0
    do_turns(g)
    at = g.co["TW"].cell
    do(g, PASS, PASS, PASS, PASS)
    eq(g.co["TW"].cell, (at[0] - 1, at[1]), "sold out: up one")


def do_turns(g):
    """Get through the operating round with the fewest decisions."""
    while g.mode == "or" and not g.over:
        q = g.question()
        if q["kind"] != "operate":
            do(g, g.legal()[0])
            continue
        c = g.co[q["co"]]
        step = g.turn["step"]
        if step == "trade":
            if not g.turn["built"]:
                g.turn["built"] = True  # not about building
            do(g, PAY)
        elif not c.harvesters:
            do(g, {"do": "harvester", "face": R.harvesters[g.on_sale()]["faces"][0]})
        else:
            do(g, END)


def t_dividend():
    g = started()
    c = g.co["TW"]
    c.harvesters = [[0, 0], [0, 0]]
    g.shares["TW"], c.ipo, c.pool = [5, 2, 0, 0], 2, 1
    do(g, {"do": "harvest"})
    eq(sum(c.goods), 2, "two 1s at a two-hex home")
    k = next(i for i in range(5) if g.turn["got"][i])
    h = g.clone()
    h.turn["got"][k] -= 1  # as selling it to a company does, in place or not
    eq(sum(next(s for s in h.stats if s["kind"] == "harvest")["got"]), 2, "its own list")
    h.turn["got"][k] += 1
    i = started()
    i.co["TW"].harvesters = [[0, 0], [0, 0]]
    i.apply({"do": "harvest"})
    j = next(x for x in range(5) if i.turn["got"][x])
    i.apply({"do": "sell", "good": GOODS[j], "n": 1})
    eq(sum(next(s for s in i.stats if s["kind"] == "harvest")["got"]), 2, "nor as it is sold to the market")
    h.apply({"do": "sell", "good": GOODS[k], "n": 1})
    eq(sum(next(s for s in h.stats if s["kind"] == "harvest")["got"]), 2, "the record of it doesn't shrink as it is sold")
    refuse(g, buy("iron"), "the harvest is in")
    g.turn["sold"], g.bank = 157, g.bank
    a, b, cash, cell = g.cash[0], g.cash[1], c.cash, c.cell
    do(g, PAY)
    eq((g.cash[0] - a, g.cash[1] - b), (75, 30), "$15 a share")
    eq(c.cash - cash, 15 + 7, "the pool share and the odd $7")
    eq(c.cell, R.moved(cell, 1), "by the $150 paid")
    refuse(g, {"do": "withhold"}, "the dividend is done")
    g = started()
    c = g.co["TW"]
    c.harvesters = [[0, 0], [0, 0]]
    do(g, {"do": "harvest"})
    refuse(g, {"do": "withhold"}, "nothing was sold")
    k = next(i for i in range(5) if g.turn["got"][i])
    cash, cell, red = c.cash, c.cell, g.cash[0]
    do(g, {"do": "sell", "good": GOODS[k], "n": 1})
    eq(c.cash, cash, "not in the treasury yet")
    do(g, {"do": "withhold"})
    eq((c.cash, g.cash[0], c.cell), (cash + 20, red, R.moved(cell, -1)), "withheld: all to the treasury, left")
    g = started()
    g.co["TW"].goods = [0, 0, 2, 0, 0]
    g.co["TW"].harvesters = [[0, 0]]
    do(g, {"do": "harvest"})
    old = 2 if g.turn["got"][2] == 0 else None
    if old:
        refuse(g, {"do": "sell", "good": "bread", "n": 1}, "only 0 bread of this harvest")


def t_home():
    g = started((("TW", 80), ("CC", 70)), home=False)
    refuse(g, PAY, "build its home first")
    refuse(g, {"do": "road", "at": R.geo.edges[0]}, "home comes first")
    inland = next(c for c in R.geo.corners if len(R.geo.touch[c]) == 3)
    do(g, buy("iron"), buy("bread"), buy("brick"))
    refuse(g, {"do": "village", "at": inland}, "can't build a village")
    one = next(c for c in R.geo.coast if len(R.geo.touch[c]) == 1)
    do(g, {"do": "village", "at": one})
    eq(g.has_home("TW"), True, "home")
    refuse(g, {"do": "deal", "with": "CC", "take": {"iron": 1}, "pay": 5}, "no marker on the board")
    # money kept for the home: cases from test-harvest.lua ($20 goods cost 26 each, a village 78)
    g = started(home=False, cash=110)
    do(g, buy("lumber"))
    eq(g.co["TW"].cash, 84, "lumber leaves 84")
    refuse(g, buy("lumber"), "couldn't pay for its home")
    do(g, buy("iron"))
    refuse(g, buy("iron"), "couldn't pay for its home")
    g = started(home=False, cash=112)
    g.stock = [5, 5, 1, 0, 1]
    eq(g.village_cost("TW"), 112, "iron must be imported")
    refuse(g, buy("lumber"), "couldn't pay for its home")
    g = started(home=False, cash=60)
    do(g, buy("brick"))  # can't pay for a village anyway, so it isn't held up
    g = started(home=False, cash=110)
    g.stock = [5, 5, 5, 1, 5]
    do(g, buy("iron"), {"do": "sell", "good": "iron", "n": 1})
    eq(g.stock[3], 1, "it may sell back the last iron, since it can buy it again")
    g = started((("TW", 80), ("CC", 70)), home=False, cash=110)
    cc = g.co["CC"]
    g.board.sites[one] = [0, ["CC"]]
    cc.goods = [1, 0, 0, 2, 0]
    refuse(g, {"do": "deal", "with": "CC", "take": {"iron": 1}, "pay": 59}, "couldn't pay for its home")
    do(g, {"do": "deal", "with": "CC", "take": {"iron": 1}, "pay": 58})
    eq(g.question()["kind"], "consent", "the other president is asked")
    do(g, {"do": "accept"})
    eq((g.co["TW"].cash, cc.goods[3]), (52, 1), "on its own turn a new company may deal")


def t_building():
    g = started()
    home = g.board.markers("TW")[0]
    c = g.co["TW"]
    c.goods = [9] * 5
    e = next(x for x in R.geo.edges if home not in x)
    refuse(g, {"do": "road", "at": e}, "isn't a free edge")
    e = g.board.road_spots("TW")[0]
    do(g, {"do": "road", "at": e})
    refuse(g, {"do": "road", "at": g.board.road_spots("TW")[0]}, "it has built")
    b = g.board
    d = [x for x in e.split("-") if x != home][0]
    f = next(x for x in R.geo.adj[d] if x != home)
    eq(g.village_sites("TW"), [], "no village next to the home")
    b.roads.add(edge(d, f))
    eq(g.village_sites("TW"), [f], "two roads away there is")
    b.sites[f] = [0, ["CC"]]
    eq(b.blocks("TW", f), True, "a full village of someone else's")
    eq(any(f in x for x in b.road_spots("TW")), False, "may be reached but not passed")
    eq(b.reach("TW") >= {home, d, f}, True, "reached")
    b.sites[f] = [1, ["CC"]]
    eq(any(f in x for x in b.road_spots("TW")), True, "an empty slot doesn't block")
    # two roads for the price of one, the second from the first
    h = started()
    cw = h.co["TW"]
    cw.goods = [1, 1, 0, 0, 0]
    pairs = h.road_pairs("TW")
    eq(len({frozenset(p) for p in pairs}), len(pairs), "each pair once")
    x, y = next(p for p in pairs if p[1] not in h.board.road_spots("TW"))
    refuse(h, {"do": "road", "at": [y, x]}, "isn't a free edge")
    refuse(h, {"do": "road", "at": [x, x]}, "isn't a free edge")
    refuse(h, {"do": "road", "at": [x, y, pairs[0][0]]}, "one to 2 roads")
    refuse(h, {"do": "road", "at": []}, "one to 2 roads")
    eq((cw.goods, h.board.roads), ([1, 1, 0, 0, 0], set()), "a refusal costs nothing and lays nothing")
    for p in pairs:
        k = h.clone()
        k.apply({"do": "road", "at": list(p)})
        eq(k.board.roads, set(p), "every pair can be laid")
    do(h, {"do": "road", "at": [x, y]})
    eq((cw.goods, h.board.roads, h.turn["built"]), ([0] * 5, {x, y}, True), "one brick and one lumber for both, and that is the build")
    h = started(roads_per_build=1)
    h.co["TW"].goods = [1, 1, 0, 0, 0]
    refuse(h, {"do": "road", "at": [x, y]}, "one road")
    # home in OR 1, two roads, and the second village in OR 3
    h = started()
    h.co["TW"].goods = [1, 1, 1, 1, 1]
    far = next(list(p) for p in h.road_pairs("TW") if any(R.geo.touch[c] and len(R.geo.touch[c]) == 3 and h.board.free_corner(c) for c in p[1].split("-")) and p[1] not in h.board.road_spots("TW"))
    do(h, {"do": "road", "at": far})
    eq(h.village_sites("TW") != [], True, "two roads reach a village site at once")
    g.turn["built"] = False
    g.phase = 2
    cash = c.cash
    do(g, {"do": "slot", "at": f})
    eq((c.cash, b.sites[f]), (cash - 100, [1, ["CC", "TW"]]), "a slot in a town")
    g.turn["built"] = False
    refuse(g, {"do": "upgrade", "at": f}, "can't upgrade")
    do(g, {"do": "upgrade", "at": home})
    eq(b.sites[home], [1, ["TW"]], "its own village: the new slot stays open")
    g.turn["built"], g.phase = False, 4
    do(g, {"do": "upgrade", "at": home})
    eq(b.sites[home][0], 2, "cities in brown")


def t_pieces():
    eq(R.pieces, [None, 6, 3], "six towns and three cities")
    g = started()
    home, c, spots = g.board.markers("TW")[0], g.co["TW"], []
    g.board.roads = set(R.geo.edges)
    for x in R.geo.corners:
        if g.board.free_corner(x):
            g.board.sites[x] = [0, []]
            spots.append(x)
    g.phase, c.goods = 2, [9] * 5
    for x in spots[:6]:
        eq(g.pieces_left(1), 6 - spots.index(x), "towns left")
        do(g, {"do": "upgrade", "at": x, "marker": False})
        g.turn["built"] = False
        c.goods = [9] * 5
    eq((g.pieces_left(1), g.upgrade_sites("TW")), (0, []), "the last town is gone")
    refuse(g, {"do": "upgrade", "at": spots[6]}, "no town left in the supply")
    own(g, 5, 0)
    g.phase = 2
    refuse(g, {"do": "use", "private": 5, "at": spots[6]}, "can't upgrade")
    g.phase = 4
    eq(c.goods, [9] * 5, "refused before anything is paid")
    g.phase = 4
    for k, x in enumerate(spots[:3]):
        do(g, {"do": "upgrade", "at": x, "marker": False})
        g.turn["built"] = False
        c.goods = [9] * 5
        eq((g.pieces_left(1), g.pieces_left(2)), (k + 1, 2 - k), "a town that becomes a city goes back")
    refuse(g, {"do": "upgrade", "at": spots[3]}, "no city left in the supply")
    do(g, {"do": "upgrade", "at": spots[6], "marker": False})
    eq(g.pieces_left(1), 2, "and may be built again")
    g = started()
    g.rules = Rules({"pieces": [None, None, None]})
    eq(g.pieces_left(1), None, "or without a limit")


def t_colonized():
    def nearly(**kw):
        """One town short: six towns less one, three cities, and a village to make the last."""
        g = started(cash=2000, **kw)
        g.board.roads, g.phase = set(R.geo.edges), 4
        spots = [x for x in R.geo.corners if g.board.free_corner(x) and (g.board.sites.__setitem__(x, [0, []]) or True)]
        for x in spots[:3]:
            g.board.sites[x][0] = 2
        for x in spots[3:8]:
            g.board.sites[x][0] = 1
        g.co["TW"].harvesters, g.co["TW"].goods, g.set_ors, g.or_in_set = [[4, 0]], [9] * 5, 3, 2
        return g, spots
    g, spots = nearly()
    eq((g.pieces_left(1), g.pieces_left(2), g.colonized), (1, 0, None), "one town short")
    do(g, {"do": "upgrade", "at": spots[8], "marker": False})
    eq(g.colonized, "set", "the last one is built")
    eq([s["co"] for s in g.stats if s["kind"] == "colonized"], ["TW"], "by whom")
    def finish(g, ors):
        for _ in range(ors):
            o = g.ors_played
            while g.ors_played == o and g.mode == "or" and not g.over:
                q = g.question()
                if g.turn["step"] == "trade":
                    g.co["TW"].goods = [0] * 5
                    do(g, PAY)
                elif not g.co["TW"].harvesters:
                    do(g, {"do": "harvester", "face": R.harvesters[g.on_sale()]["faces"][0]})
                else:
                    do(g, END)
                g.co["TW"].cell = R.par_cell[80] if g.co["TW"].par else None
    finish(g, 2)
    eq((g.mode, g.over, g.colonized), ("sr", False, "last"), "its set is finished, all of it, and there is a stock round")
    do(g, PASS, PASS, PASS, PASS)
    eq((g.mode, g.or_in_set, g.set_ors), ("or", 1, 3), "then a set of three")
    finish(g, 2)
    eq((g.over, g.or_in_set), (False, 3), "all three are played")
    finish(g, 1)
    eq((g.over, g.stopped, g.broke), (True, False, False), "and the game is over")
    # with a town to spare, or a city, it isn't
    for lv, k in ((1, 3), (2, 0)):
        g, spots = nearly()
        g.board.sites[spots[k]][0] = 0
        do(g, {"do": "upgrade", "at": spots[8], "marker": False})
        eq(g.colonized, None, "all of both, not one of them")
    # a town that becomes a city goes back, so the sixth town and third city must stand together
    g, spots = nearly()
    g.board.sites[spots[0]][0] = 0
    g.board.sites[spots[8]][0] = 1
    eq((g.pieces_left(1), g.pieces_left(2)), (0, 1), "a city short")
    do(g, {"do": "upgrade", "at": spots[3], "marker": False})
    eq((g.colonized, g.pieces_left(1)), (None, 1), "its town has gone back")
    # a free town counts, and it can't be undone by a failure
    g, spots = nearly()
    own(g, 5, 0)
    g.phase = 2
    do(g, {"do": "use", "private": 5, "at": spots[8], "marker": False})
    eq(g.colonized, "set", "by Migration")
    g.turn["built"] = False
    do(g, {"do": "pay"} )
    g._fail("TW", "test")
    eq(g.colonized, "set", "it stays so")
    # the bank is a backstop: whichever comes first
    g, spots = nearly()
    do(g, {"do": "upgrade", "at": spots[8], "marker": False})
    g.broke = True
    finish(g, 2)
    eq(g.over, True, "a broken bank ends it with the set, as ever")


def t_harvesters():
    g = started(cash=2000)
    c = g.co["TW"]
    g.turn["built"] = True
    do(g, PAY, *[{"do": "harvester"}] * 4)
    refuse(g, {"do": "harvester"}, "limit of 4")
    do(g, END)
    g = started((("TW", 80), ("CC", 70)), cash=3000)
    g.turn["built"] = True
    g.left = [0, 1, 1, 1, 1, 1, 12]
    g.co["CC"].harvesters = [[0, 0], [0, 0], [1, 1]]
    c = g.co["TW"]
    do(g, PAY)
    refuse(g, {"do": "harvester"}, "choose a face")
    do(g, {"do": "harvester", "face": "1+1"})
    eq(g.phase_number(), 2, "phase 2")
    do(g, {"do": "harvester"})
    eq((g.phase_number(), len(g.co["CC"].harvesters)), (3, 1), "the 2+1 rusts the 1s")
    do(g, {"do": "harvester", "face": "2+2"})
    eq((g.phase_number(), g.limit(), len(c.harvesters), g.co["CC"].harvesters), (4, 3, 2, []), "the 2s rust")
    do(g, {"do": "harvester", "face": "3+2"})
    eq((g.phase_number(), g.question()["kind"]), (5, "discard"), "over the new limit of 2: the president chooses")
    do(g, {"do": "discard", "n": 0})
    refuse(g, {"do": "harvester", "face": "4+2"}, "limit of 2")
    eq([R.harvesters[h[0]]["phase"] for h in c.harvesters], [4, 5], "what it kept")
    # forced purchases
    g = started(cash=50)
    g.turn["built"] = True
    g.co["TW"].goods = [1, 0, 0, 0, 0]
    do(g, PAY)
    refuse(g, END, "must buy")
    purse = g.cash[0]
    do(g, {"do": "harvester"})
    eq((g.co["TW"].cash, g.co["TW"].goods[0], g.cash[0]), (0, 0, purse - 10), "goods first, then the president")
    g = started((("TW", 80), ("CC", 70)), cash=0)
    g.turn["built"] = True
    g.shares["CC"], g.co["CC"].ipo = [2, 6, 0, 0], 2
    g.bank += g.cash[0]
    g.cash[0] = 0
    do(g, PAY, {"do": "harvester"})
    eq(g.question()["kind"], "forced", "the president must sell shares")
    refuse(g, {"do": "sell", "co": "TW", "n": 1}, "can't be sold")
    do(g, {"do": "sell", "co": "CC", "n": 2})
    eq((g.co["TW"].harvesters, g.cash[0]), ([[0, 0]], 60), "$70 twice, less $80")
    g = started(cash=0)
    g.turn["built"] = True
    g.bank += g.cash[0] - 79
    g.cash[0] = 79
    home = g.board.markers("TW")[0]
    do(g, PAY, {"do": "harvester"})
    eq((g.co["TW"].par, g.cash[0], g.board.sites[home], g.shares["TW"]), (None, 79, [0, []], [0] * 4), "it fails; the president keeps the cash")
    g = started((("TW", 80), ("CC", 70)))
    g.co["TW"].harvesters = [[0, 0]]
    do(g, PAY, END)
    eq(g.co["TW"].par, 80, "doing nothing isn't punished")


def t_storage():
    g = started()
    c = g.co["TW"]
    c.harvesters, c.goods = [[0, 0]], [2, 2, 0, 0, 1]
    g.turn["built"] = True
    do(g, PAY)
    refuse(g, END, "may keep 3")
    cash = c.cash
    do(g, {"do": "give", "good": "brick", "n": 2})
    refuse(g, {"do": "give", "good": "lumber", "n": 1}, "only what is over")
    eq((c.cash, g.stock[0]), (cash, 7), "back to the market, unpaid")
    do(g, END)


def t_deals():
    g = started((("TW", 80), ("CC", 70)), cash=300)
    tw, cc = g.co["TW"], g.co["CC"]
    cc.goods, tw.goods = [0, 0, 0, 2, 0], [1, 0, 0, 0, 0]
    refuse(g, {"do": "deal", "with": "CC", "take": {"iron": 1}, "pay": 0}, "must pay at least")
    refuse(g, {"do": "deal", "with": "CC", "take": {"iron": 3}, "pay": 9}, "doesn't have")
    refuse(g, {"do": "deal", "with": "CC", "pay": 9}, "no goods change hands")
    do(g, {"do": "deal", "with": "CC", "take": {"iron": 1}, "give": {"brick": 1}, "pay": 0, "say": "swap?"})
    eq(g.question()["seat"], 1, "asks the other president")
    do(g, {"do": "refuse", "say": "no"})
    eq(tw.goods[0], 1, "nothing happened")
    tw.harvesters = [[0, 0]]
    do(g, {"do": "harvest"})
    k = next(i for i in range(5) if g.turn["got"][i])
    refuse(g, {"do": "deal", "with": "CC", "take": {"iron": 1}, "pay": 5}, "only sold")
    do(g, {"do": "deal", "with": "CC", "give": {GOODS[k]: 1}, "pay": -250}, {"do": "accept"})
    eq((cc.cash, tw.cash, g.turn["sold"]), (50, 300, 250), "an absurd price, into the pot")
    red = g.cash[0]
    do(g, PAY)
    eq((g.cash[0] - red, R.cells[tw.cell][0]), (150, R.cells[R.moved(R.par_cell[80], 2)][0]), "and out as a dividend")


def t_end():
    g = started(cash=500)
    g.bank, g.cash[3] = 50, g.cash[3] + g.bank - 50
    g.co["TW"].harvesters = [[0, 0]]
    g.turn["built"] = True
    g.turn["sold"] = 0
    g.from_bank(seat=2, n=60)
    eq(g.broke, True, "broken")
    do(g, PAY, END)
    eq(g.over, True, "the set is finished and the game is over")
    eq(g.worth(0), g.cash[0] + 6 * g.price("TW"), "cash and shares at market price")


def own(g, i, owner):
    """Give a private to a seat."""
    g.private_owner[i] = owner


def t_more_stock():
    g = started()
    g.shares["TW"], g.co["TW"].ipo, g.co["TW"].pool = [6, 3, 0, 0], 0, 1
    do_turns(g)
    at = g.co["TW"].cell
    do(g, *[PASS] * 4)
    eq(g.co["TW"].cell, at, "a share in the pool: it isn't sold out")
    g = started()
    do_turns(g)
    g.srs["seat"] = 1
    do(g, {"do": "par", "co": "HH", "par": 65}, PASS, PASS, PASS, PASS)
    eq(g.priority, 2, "priority to the player after the last to buy")
    g = started((("TW", 80),))
    eq(g.co["TW"].cash, 800, "floats with ten times par")
    # the certificate limit: a president's certificate is one, and companies in the yellow zone don't count
    g = started()
    do_turns(g)
    for cid, n in (("HH", 6), ("FH", 5), ("AS", 4)):
        g.co[cid].par, g.co[cid].cell, g.co[cid].president, g.co[cid].ipo = 80, R.par_cell[80], 0, 10 - n
        g.shares[cid][0] = n
    eq(g.certs(0), 5 + 5 + 4 + 3, "certificates")
    g.srs["seat"], g.cert_limit = 0, 17
    g.cash[0] += 500
    g.bank -= 500
    refuse(g, {"do": "buy", "co": "AS", "from": "ipo"}, "certificate limit of 17")
    g.co["HH"].cell = next(c for c, v in R.cells.items() if v[1])
    eq(g.certs(0), 12, "yellow ones are free")
    do(g, {"do": "buy", "co": "AS", "from": "ipo"})
    own(g, 0, 0)
    eq(g.certs(0), 14, "a private counts")
    g.phase = 4
    eq(g.certs(0), 14, "and still in phase 5: until it is closed")


def t_must_sell():
    g = started()
    do_turns(g)
    g.srs["seat"], g.cert_limit = 0, 4
    for a in (PASS, {"do": "buy", "co": "TW", "from": "ipo"}, {"do": "par", "co": "HH", "par": 65}):
        refuse(g, a, "must sell")
    eq({a["do"] for a in g.legal()}, {"sell"}, "only selling is offered")
    do(g, {"do": "sell", "co": "TW", "n": 1}, PASS)
    g.srs["seat"], g.cert_limit, g.co["TW"].pool = 0, 3, 5
    g.shares["TW"], g.co["TW"].ipo = [5, 0, 0, 0], 0
    do(g, PASS)  # the pool is full, so it can't be demanded
    g = started()
    g.mode = "sr"
    g.cert_limit, g.srs["seat"], g.srs["passes"] = 4, 0, 0
    do(g, PASS)  # nobody can sell in the first stock round


def t_order():
    g = started((("TW", 80), ("CC", 80), ("HH", 70)))
    ids = lambda: [c.id for c in g.order()]
    eq(ids(), ["TW", "CC", "HH"], "price, then first to arrive")
    same = [c for c, v in R.cells.items() if v[0] == 80]
    right, up = max(same, key=lambda c: c[1]), min(same)
    g.co["HH"].cell = right
    eq(ids()[0], "HH", "then further right")
    g.co["TW"].cell, g.co["CC"].cell, g.co["HH"].cell = (6, 4), (6, 4), (6, 4)
    g.co["TW"].rank, g.co["CC"].rank, g.co["HH"].rank = 5, 4, 3
    eq(ids(), ["HH", "CC", "TW"], "the first there first")
    above = [(a, b) for a in R.cells for b in R.cells if a[1] == b[1] and a[0] < b[0] and R.cells[a][0] == R.cells[b][0] and a[1] >= 0]
    if above:
        g.co["CC"].cell, g.co["TW"].cell = above[0]
        eq(ids().index("CC") < ids().index("TW"), True, "then higher")
    g = started()
    g.phase = 2
    do_turns(g)
    do(g, *[PASS] * 4)
    eq(g.set_ors, 2, "two ORs in green")
    do_turns(g)
    eq((g.ors_played, g.sr), (3, 3), "both were played")
    eq([x.split(",")[0] for x in g.log if x.startswith("OR ")], ["OR 1 (1.1)", "OR 2 (2.1)", "OR 3 (2.2)"], "each by its number, its stock round and its place in the set")


def t_cubes():
    """The cubes are a limit: no harvest, import or Importer beyond what is left in the supply."""
    g = started()
    eq(g.rules.cubes, 65, "65 of each good in the box")
    eq(sum(g.supply(x) for x in range(5)), 5 * 65 - sum(g.stock), "the market stock is out of the supply")
    g.stock[4] = 64   # gold: 1 cube left
    for c in g.co.values():
        c.goods[4] = 0
    eq(g.supply(4), 1, "1 gold left")
    refuse_fn = lambda: g._from_supply([0, 0, 0, 0, 2])
    try:
        refuse_fn()
        raise AssertionError("2 gold should not come out of a supply of 1")
    except Illegal as e:
        assert "only 1 gold left" in str(e), e
    g._from_supply([0, 0, 0, 0, 1])   # 1 is fine
    g.stock[4] = 7
    g.check()


def t_sell_down_and_caps():
    """Over 60% of a company that has left yellow: sell down. A forced sale covers the shortfall and no more."""
    g = started()
    c = g.co["TW"]
    yellow = next(k for k, v in g.rules.cells.items() if v[1])
    plain = next(k for k, v in g.rules.cells.items() if not v[1] and k[1] >= 0)
    s = c.president
    g.shares["TW"] = [0] * g.n
    g.shares["TW"][s], c.ipo, c.pool = 7, 3, 0
    g.sr = 2
    c.cell = yellow
    eq((g.over_sixty(s), g.must_sell(s)), ([], False), "in yellow, 70% is allowed")
    c.cell = plain
    eq((g.over_sixty(s), g.must_sell(s)), (["TW"], True), "out of yellow, it must be sold down")
    assert "more than 60% of TW" in g.sell_down_why(s), g.sell_down_why(s)
    # the forced sale: at most the shares that cover the shortfall
    g2 = started(companies=(("TW", 80), ("CC", 100)))
    tw, p = g2.co["TW"], g2.co["TW"].president
    i = 1
    price = g2.rules.harvesters[i]["price"]
    tw.cash, g2.cash[p] = 0, 0
    most = dict(g2.forced_sales("TW", p, i)).get("CC", 0)
    eq(most, min(g2._max_sale("CC", p), -(-price // g2.price("CC"))), "only enough shares to cover it")


def t_bandit_stays():
    """Once on the island, the bandit stays on it."""
    g = started(robber=True)
    g.board.robber = 0
    g.pending.append({"seat": 0, "kind": "robber"})
    refuse(g, {"do": "move", "hex": None}, "stays on it")
    assert {"do": "move", "hex": None} not in g.legal(), "and off the island is not offered"


def t_robber():
    """The variant: bribes set aside, the highest paid at the round's end, and a hex that produces nothing."""
    g = started(robber=True, robber_gives=False)   # the old form: the good leaves the game
    do_turns(g)
    eq(g.sr, 2, "the second stock round")
    s = g.question()["seat"]
    cash = list(g.cash)
    refuse(g, {"do": "bribe", "total": 0}, "at least $1")
    refuse(g, {"do": "bribe", "total": cash[s] + 1}, f"you have ${cash[s]}")
    do(g, {"do": "bribe", "total": 30})
    eq((g.cash[s], g.worth(s)), (cash[s] - 30, g.worth(s)), "set aside, and still yours")
    assert g.question()["seat"] != s, "a bribe is the last action of a turn"
    eq((g.srs["passes"], g.srs["last"]), (0, s), "and it is an action, not a pass")
    t = g.question()["seat"]
    do(g, {"do": "bribe", "total": 40})   # a rival raises; the turn goes on round
    while g.question()["seat"] != s:
        do(g, PASS)
    refuse(g, {"do": "bribe", "total": 30}, "raised above your $30")
    # a bribe comes after a buy: the buyer's turn stays open for it, and nothing else
    buy = next((a for a in g.legal() if a.get("do") == "buy"), None)
    if buy is not None:
        do(g, buy)
        eq((g.question()["seat"], g.question().get("bought")), (s, True), "after a buy, the turn waits for a bribe")
        refuse(g, buy, "only a bribe may follow")
    before = g.cash[s]
    do(g, {"do": "bribe", "total": 40})
    eq(g.cash[s], before - 10, "a raise adds only the difference")
    s_back, t_now = g.cash[s] + 40, g.cash[t]
    g.check()
    while g.mode == "sr" and g.question()["kind"] == "stock":
        do(g, PASS)
    q = g.question()
    eq((q["kind"], q["seat"]), ("robber", t), "a tie goes to whoever reached it first")
    eq((g.cash[s], g.cash[t]), (s_back, t_now), "the winner pays, the other is paid back")
    eq(g.priority, (s + 1) % g.n, "a bribe counts as an action for priority")
    g.check()
    home = g.board.markers("TW")[0]
    h = R.geo.touch[home][0]
    assert len(R.geo.touch[home]) == 2, "a two-hex home"
    before = sum(g.board.check_harvest("TW", [(1, 1)], g.board.best_harvest("TW", [(1, 1)], [20] * 5))[1])
    g.co["TW"].goods = [0, 0, 0, 0, 0]
    do(g, {"do": "move", "hex": h})
    eq(g.board.robber, h, "on the hex, and nothing to take")
    after = sum(g.board.check_harvest("TW", [(1, 1)], g.board.best_harvest("TW", [(1, 1)], [20] * 5))[1])
    eq(after, before - 1, "which produces nothing")
    eq(g.board.check_harvest("TW", [(2, 0)], [[0, home, [h], []]])[0], f"hex {h} is under the robber and produces nothing", "and can't be taken")
    # the theft: a company there that holds goods must lose one, of the winner's choice
    g.pending.append({"seat": 1, "kind": "robber"})
    g.co["TW"].goods = [0, 0, 2, 1, 0]
    refuse(g, {"do": "move", "hex": h}, "name one of TW")
    refuse(g, {"do": "move", "hex": h, "co": "TW", "good": "brick"}, "TW holds no brick")
    refuse(g, {"do": "move", "hex": h, "co": "CC", "good": "iron"}, "name one of TW")
    iron = g.stock[3]
    do(g, {"do": "move", "hex": h, "co": "TW", "good": "iron"})
    eq((g.co["TW"].goods, g.stock[3]), ([0, 0, 2, 0, 0], iron), "removed, and not to the market")
    g.pending.append({"seat": 1, "kind": "robber"})
    far = next(x for x in range(len(R.geo.hexes)) if not g.robbed(x))
    refuse(g, {"do": "move", "hex": far, "co": "TW", "good": "bread"}, "nothing is taken")
    do(g, {"do": "move", "hex": far})
    # a company whose only hex is under the bandit has nothing to harvest, and isn't offered it
    h2 = started((("TW", 80),), robber=True)
    h2.co["TW"].harvesters = [[0, 0]]
    old = h2.board.markers("TW")[0]
    one = next(c for c in R.geo.coast if len(R.geo.touch[c]) == 1 and h2.board.free_corner(c))
    del h2.board.sites[old]
    h2.board.sites[one] = [0, ["TW"]]
    assert {"do": "harvest"} in h2.legal(), "offered"
    h2.board.robber = R.geo.touch[one][0]
    eq({"do": "harvest"} in h2.legal(), False, "not with its only hex robbed")
    refuse(h2, {"do": "harvest"}, "nothing it can harvest")
    g2 = started()
    do_turns(g2)
    refuse(g2, {"do": "bribe", "total": 10}, "isn't used in this game")
    # the option being tested: the good taken goes to a started company of the winner's choice
    gv = started((("TW", 80), ("CC", 70)), robber=True, robber_gives=True)
    hv = R.geo.touch[gv.board.markers("TW")[0]][0]
    gv.pending.append({"seat": 1, "kind": "robber"})
    gv.co["TW"].goods, gv.co["CC"].goods = [0, 0, 0, 2, 0], [0, 0, 0, 0, 0]
    refuse(gv, {"do": "move", "hex": hv, "co": "TW", "good": "iron"}, "give the good to one of CC")
    refuse(gv, {"do": "move", "hex": hv, "co": "TW", "good": "iron", "to": "TW"}, "give the good to one of CC")
    refuse(gv, {"do": "move", "hex": hv, "co": "TW", "good": "iron", "to": "HH"}, "give the good to one of CC")
    assert {"do": "move", "hex": hv, "co": "TW", "good": "iron", "to": "CC"} in gv.legal(), "offered"
    do(gv, {"do": "move", "hex": hv, "co": "TW", "good": "iron", "to": "CC"})
    eq((gv.co["TW"].goods[3], gv.co["CC"].goods[3]), (1, 1), "moved from the robbed company to the chosen one")
    g.pending.append({"seat": 1, "kind": "robber"})
    g.co["TW"].goods = [0, 0, 0, 1, 0]
    refuse(g, {"do": "move", "hex": h, "co": "TW", "good": "iron", "to": "TW"}, "removed, not given")


def t_slot_fees():
    """A slot is paid to the companies already there, split equally; with nobody there, to the bank."""
    for level, there, want in ((1, ["CC"], {"CC": 100}), (2, ["CC"], {"CC": 200}), (2, ["CC", "HH"], {"CC": 100, "HH": 100}), (1, [], {}), (0, [], {}), (2, ["FH"], {"FH": 200})):
        g = started((("TW", 80), ("CC", 70), ("HH", 70), ("FH", 70)), cash=1000)
        home = g.board.markers("TW")[0]
        at = next(c for c in R.geo.corners if g.board.free_corner(c) and c not in R.geo.adj[home])
        g.board.sites[at] = [level, list(there)]
        g.board.roads |= set(R.geo.edges)
        before, bank = {c: g.co[c].cash for c in g.co}, g.bank
        do(g, {"do": "slot", "at": at})
        fee = (40, 100, 200)[level]
        eq(g.co["TW"].cash, 1000 - fee, f"pays ${fee}")
        eq({c: g.co[c].cash - before[c] for c in g.co if c != "TW" and g.co[c].cash != before[c]}, want, f"paid to {there or 'the bank'}")
        eq(g.bank - bank, 0 if there else fee, "the bank keeps only what nobody else gets")
        eq(g.board.sites[at][1], there + ["TW"], "and the marker is placed")
        g.check()
    g = started((("TW", 80), ("CC", 70)), cash=1000)
    home = g.board.markers("TW")[0]
    at = next(c for c in R.geo.corners if g.board.free_corner(c) and c not in R.geo.adj[home])
    g.board.sites[at], g.board.roads = [1, ["CC"]], g.board.roads | set(R.geo.edges)
    assert f"{at} $100 to CC" in view.network(g, "TW"), "who is paid is shown"


def t_privates():
    use = lambda i, **k: {"do": "use", "private": i, **k}
    YES, NO = {"do": "accept"}, {"do": "refuse"}
    # income, until phase 5
    for phase, paid in ((0, 5), (3, 5), (4, 0), (6, 0)):
        g = started()
        own(g, 0, 2)
        g.phase, red, g.mode = phase, g.cash[2], "sr"
        g._start_or()
        eq(g.cash[2] - red, paid, f"paid in phase {g.phase_number()}")
    # when: the phases in which each can be used
    for i, phases in enumerate(([1, 2, 3, 4, 5, 6, 8], [3, 4, 5, 6, 8], [3, 4, 5, 6, 8], [1, 2, 3, 4, 5, 6, 8], [1, 2, 3, 4, 5, 6, 8], [3, 4, 5, 6, 8], [5, 6, 8])):
        ok = []
        for k in range(7):
            g = started()
            own(g, i, 0)
            g.phase = k
            if g.why_not_use(i) is None:
                ok.append(g.phase_number())
        eq(ok, phases, R.privates[i]["name"])
    g = started()
    refuse(g, use(0, good="iron"), "no player owns that")
    own(g, 1, 0)
    refuse(g, use(1, take={"iron": 2}), "can't be used in this phase")
    eq(g.turn["offers"], 0, "a refusal costs no offer")
    # the Windfall: from the market's stock, to any company, which must agree
    g = started((("TW", 80), ("CC", 70)))
    own(g, 0, 0)
    g.stock = [0, 5, 5, 1, 5]
    refuse(g, use(0, good="brick"), "no brick in stock")
    do(g, use(0, good="iron"))
    eq((g.co["TW"].goods, g.stock, g.private_owner[0], g.question()["kind"]), ([0, 0, 0, 1, 0], [0, 5, 5, 0, 5], "closed", "operate"), "for its own company nobody is asked")
    refuse(g, use(0, good="gold"), "no player owns that")
    g = started((("TW", 80), ("CC", 70)))
    own(g, 0, 0)
    refuse(g, use(0, good="iron", to="HH"), "no such company")
    g.stock[0] = 0
    refuse(g, use(0, good="brick", to="CC"), "no brick in stock")
    eq((g.question()["kind"], g.turn["offers"]), ("operate", 0), "nobody is asked for what can't be done")
    do(g, use(0, good="iron", to="CC", say="for you"))
    eq((g.question()["kind"], g.question()["seat"], g.private_owner[0], g.stock[3]), ("consent", 1, 0, 5), "its president is asked first")
    h = g.clone()
    do(g, YES)
    eq((g.co["CC"].goods, g.stock[3], g.private_owner[0]), ([0, 0, 0, 1, 0], 4, "closed"), "and gets it")
    do(h, NO)
    eq((h.co["CC"].goods, h.stock[3], h.private_owner[0]), ([0] * 5, 5, 0), "or doesn't, and nothing closes")
    # another player's private cannot be used: only its owner uses it, for a company they are president of
    g = started((("TW", 80), ("CC", 70)))
    own(g, 0, 1)
    refuse(g, use(0, good="iron"), "used only by its owner")
    assert not any(a.get("do") == "use" for a in g.legal()), "and it is not offered"
    # the Importer
    g = started()
    own(g, 1, 0)
    g.phase, g.stock = 2, [0] * 5
    for bad in ({"iron": 1}, {"iron": 3}, {}):
        refuse(g, use(1, take=bad), "exactly 2")
    do(g, use(1, take={"iron": 1, "brick": 1}))
    eq((g.co["TW"].goods, g.stock), ([1, 0, 0, 1, 0], [0] * 5), "any two goods, from outside the market")
    # Unexpected Demand
    g = started()
    own(g, 2, 0)
    g.phase, g.stock = 2, [12, 4, 0, 0, 0]
    for bad, why in (({}, "1 to 10"), ({"brick": 11}, "1 to 10"), ({"brick": 7, "lumber": 5}, "1 to 10"), ({"lumber": 5}, "that much in stock")):
        refuse(g, use(2, take=bad), why)
    do(g, use(2, take={"brick": 7, "lumber": 3}))
    eq((g.stock, g.co["TW"].goods, g.private_owner[2]), ([5, 1, 0, 0, 0], [0] * 5, "closed"), "ten of any mix, gone")
    # goods at any point of the turn, roads and buildings not
    g = started(cash=2000)
    for i in (0, 2, 3, 4):
        own(g, i, 0)
    g.phase = 2
    g.turn["built"] = True
    refuse(g, use(4, at=g.village_sites("TW")[0] if g.village_sites("TW") else "c01"), "has built this turn")
    do(g, PAY, use(0, good="iron"), use(2, take={"gold": 1}))
    refuse(g, use(3, at=[g.board.road_spots("TW")[0]]), "the dividend is done")
    # the Highway Team
    def with_roads(**kw):
        h = started(**kw)
        own(h, 3, 0)
        h.co["TW"].goods = [1, 1, 1, 1, 1]
        return h
    g = with_roads()
    r = g.board.road_spots("TW")[0]
    do(g, use(3, at=[r]))
    eq((g.private_owner[3], r in g.board.roads, g.turn["built"], g.co["TW"].goods), ("closed", True, False, [1] * 5), "free roads close it, and aren't the build")
    h = with_roads()
    pair = next(list(p) for p in h.road_pairs("TW") if p[1] not in h.board.road_spots("TW"))
    do(h, use(3, at=pair))
    do(h, {"do": "village", "at": h.village_sites("TW")[0]})
    eq((len(h.board.markers("TW")), h.co["TW"].goods), (2, [0, 1, 0, 0, 1]), "two free roads and then a village they reach, in one turn")
    h = with_roads()
    do(h, {"do": "road", "at": pair}, use(3, at=[next(x for x in h.board.road_spots("TW") if x not in pair)]))
    eq((len(h.board.roads), h.co["TW"].goods[:2]), (3, [0, 0]), "or after the build")
    h = with_roads(home=False)
    refuse(h, use(3, at=pair), "home comes first")
    h = with_roads()
    h.co["TW"].harvesters = [[0, 0]]
    do(h, {"do": "harvest"})
    refuse(h, use(3, at=pair), "the harvest is in")
    h = with_roads()
    refuse(h, use(3, at=pair + pair), "one to 2 roads")
    refuse(h, use(3, at=pair, to="CC"), "for the company whose turn it is")
    eq(h.private_owner[3], 0, "a refusal doesn't close it")
    # Settlers: a village, or the home, as the build
    g = started(home=False, cash=0)
    own(g, 4, 0)
    at = g.village_sites("TW")[0]
    do(g, use(4, at=at))
    eq((g.board.sites[at], g.turn["built"], g.private_owner[4]), ([0, ["TW"]], True, "closed"), "a home for nothing")
    g = started()
    own(g, 4, 0)
    refuse(g, use(4, at=g.board.markers("TW")[0]), "can't build a village")
    for p in pair:
        g.board.roads.add(p)
    at = g.village_sites("TW")[0]
    do(g, use(4, at=at))
    eq((len(g.board.markers("TW")), g.turn["built"], g.co["TW"].goods), (2, True, [0] * 5), "or the second, for no goods")
    refuse(g, {"do": "road", "at": pair}, "has built")
    # Migration and Population Explosion
    for i, level, phase in ((5, 0, 2), (5, 0, 4), (6, 1, 4)):
        for at_level in (0, 1, 2):
            g = started()
            own(g, i, 0)
            home, g.phase = g.board.markers("TW")[0], phase
            g.board.sites[home][0] = at_level
            if at_level == level:
                do(g, use(i, at=home))
                eq((g.board.sites[home][0], g.turn["built"], g.private_owner[i]), (level + 1, True, "closed"), "one step up")
                eq([e["what"] for e in g.stats if e["kind"] == "build"][-1], "free " + ("town" if level == 0 else "city"), "named")
            else:
                refuse(g, use(i, at=home), "can't upgrade")
    g = started()
    own(g, 6, 0)
    g.phase, home = 4, g.board.markers("TW")[0]
    g.board.sites[home][0] = 1
    for x in [c for c in R.geo.corners if c != home][:3]:
        g.board.sites[x] = [2, []]
    refuse(g, use(6, at=home), "can't upgrade")  # no city left in the supply
    # phase 5: the green ones close, the others stay
    g = started(cash=2000)
    for i in range(7):
        own(g, i, 1)
    g.turn["built"], g.left = True, [0, 0, 0, 0, 1, 1, 12]
    do(g, PAY, {"do": "harvester", "face": "3+2"})
    eq([g.private_owner[i] for i in range(7)], [1] * 7, "none closes: each stops paying and can still be used")
    # what may be used is offered, and all of it can be done
    g = started()
    for i in range(7):
        own(g, i, 0)
    for p in pair:
        g.board.roads.add(p)
    for phase, want in ((0, {0, 3, 4}), (1, {0, 3, 4}), (2, {0, 1, 2, 3, 4, 5}), (4, {0, 1, 2, 3, 4, 5})):
        g.phase = phase
        acts = [a for a in g.legal() if a["do"] == "use"]
        eq({a["private"] for a in acts}, want, f"offered in phase {g.phase_number()}")
        assert all(g.allowed(a) for a in acts), "and possible"
    refuse(g, {"do": "private", "private": 3, "price": 45}, "isn't possible")


def t_more_operating():
    g = started((("TW", 80), ("CC", 70)), home=False)
    spot = next(c for c in R.geo.coast if len(R.geo.touch[c]) == 2)
    g.board.sites[spot] = [0, []]
    refuse(g, {"do": "slot", "at": spot}, "can't place")  # a home in an open slot, but only from green
    g.phase = 2
    do(g, {"do": "slot", "at": spot})
    eq(g.has_home("TW"), True, "a slot is a home")
    g = started(cash=39)
    g.board.sites[g.board.markers("TW")[0]][0] = 1
    far = [c for c in g.board.reach("TW")][0]
    d = R.geo.adj[far][0]
    e = next(x for x in R.geo.adj[d] if x != far)
    g.board.roads |= {edge(far, d), edge(d, e)}
    g.board.sites[e] = [0, []]
    refuse(g, {"do": "slot", "at": e}, "costs $40")
    # through a blocked settlement there is no way on
    b = g.board
    b.sites[e] = [0, ["CC"]]
    f = next(x for x in R.geo.adj[e] if x != d)
    b.roads.add(edge(e, f))
    eq(f in b.reach("TW"), False, "blocked")
    b.sites[e] = [0, []]
    eq(f in b.reach("TW"), True, "open")
    # harvest of a deal is taken out of what can still be sold
    g = started((("TW", 80), ("CC", 70)), cash=300)
    tw = g.co["TW"]
    tw.harvesters = [[0, 0]]
    do(g, {"do": "harvest"})
    k = next(i for i in range(5) if g.turn["got"][i])
    tw.goods[k] += 1  # an old one of the same good
    do(g, {"do": "deal", "with": "CC", "give": {GOODS[k]: 1}, "pay": -9}, {"do": "accept"})
    refuse(g, {"do": "sell", "good": GOODS[k], "n": 1}, "only 0")
    # harvesters between companies
    g = started((("TW", 80), ("CC", 70)), cash=300)
    g.turn["built"] = True
    g.co["CC"].harvesters, g.co["TW"].harvesters = [[0, 0]], [[0, 0]] * 4
    deal = {"do": "buy_harvester", "with": "CC", "phase": 1, "price": 1}
    refuse(g, deal, "harvest, sell or pay first")
    do(g, PAY)
    refuse(g, deal, "at its limit")
    g.co["TW"].harvesters = []
    do(g, deal, {"do": "accept"})
    eq((g.co["TW"].harvesters, g.co["CC"].harvesters, g.co["CC"].cash), ([[0, 0]], [], 301), "bought for $1")
    g = started((("TW", 80), ("CC", 70)))
    g.turn["built"], g.co["TW"].goods = True, [1] * 5
    for a in (buy("iron"), {"do": "sell", "good": "iron", "n": 1}, {"do": "deal", "with": "CC", "give": {"iron": 1}, "pay": -5}):
        refuse(g, a, "trading comes before building")
    b = g.board
    b.roads = set(R.geo.edges)
    eq(g.village_sites("TW") != [], True, "connected to the whole island")
    for x in R.geo.corners:
        if len(b.markers("TW")) < 4 and b.free_corner(x):
            b.sites[x] = [0, ["TW"]]
    eq(g.village_sites("TW"), [], "with four markers placed, no village")
    g.phase = 2
    eq(len(g.upgrade_sites("TW")) >= 4, True, "but upgrades")
    # going bankrupt: the marker comes off, the settlement stays
    g = started()
    home = g.board.markers("TW")[0]
    g.co["TW"].cell = (7, 0)
    g.turn["built"] = True
    do(g, PAY)
    eq((g.co["TW"].par, g.board.sites[home]), (None, [0, []]), "into B: bankrupt")


def t_harvest_rules():
    b = Board(R.geo, [0, 1, 2, 3, 4] * 3 + [0, 1, 2, 3])
    three = [c for c in R.geo.corners if len(R.geo.touch[c]) == 3]
    p = three[0]
    q = next(c for c in three if c != p and c not in R.geo.adj[p] and not set(R.geo.touch[c]) & set(R.geo.touch[p]))
    b.sites = {p: [1, ["TW"]], q: [0, ["TW"]]}
    h = lambda visits, hs, must=True: b.check_harvest("TW", hs, visits, must)[0] or ""
    P, Q = list(R.geo.touch[p]), list(R.geo.touch[q])
    tp = b.tiles[P[0]]
    eq(h([[0, p, P[:1], [tp]]], [(1, 0)]), "", "one good and the town's bonus")
    eq("extra goods" in h([[0, p, P[:2], []]], [(1, 0)]), True, "X+0 takes one a settlement")
    eq("worked twice" in h([[0, p, P[:1], []], [1, p, P[:1], []]], [(1, 0)] * 2), True, "a hex once from a settlement")
    eq("twice" in h([[0, p, P[:1], []], [0, p, P[1:2], []]], [(2, 0)]), True, "a settlement once a harvester")
    eq("aren't connected" in h([[0, p, P[:1], []], [0, q, Q[:1], []]], [(2, 0)]), True, "unconnected")
    eq("bonus" in h([[0, p, P[:1], [tp, tp]]], [(1, 0)]), True, "a town gives one")
    eq("bonus" in h([[0, p, P[:1], [b.tiles[P[1]]]]], [(1, 0)]), b.tiles[P[1]] != tp, "of what it took there")
    other = next(g for g in range(5) if g not in b.goods_at(p))
    eq("bonus" in h([[0, p, P[:1], [other]]], [(1, 0)]), True, "produced there")
    b.roads = set(R.geo.edges)
    eq("too many settlements" in h([[0, p, P[:1], []], [0, q, Q[:1], []]], [(1, 5)]), True, "X settlements")
    eq(h([[0, p, P[:1], []], [0, q, Q[:1], []]], [(2, 0)]), "", "connected")
    eq("must take a hex" in h([[0, p, [], []]], [(1, 0)]), True, "a visit takes a hex")
    # the example in the draft: a 2+2 visiting two cities makes 8
    b.sites[p][0] = b.sites[q][0] = 2
    eq(sum(b.check_harvest("TW", [(2, 2)], b.best_harvest("TW", [(2, 2)], [20] * 5))[1]), 8, "a 2+2 at two cities")


def state(g):
    return repr((g.cash, g.bank, g.stock, g.rung, g.left, g.phase, g.pending, g.turn, g.mode, g.auc, g.priority, getattr(g, "srs", None), g.over,
                 sorted(g.board.roads), sorted(g.board.sites.items()), g.shares, g.private_owner, [vars(c) for c in g.co.values()], len(g.log), len(g.stats)))


def t_refusals_change_nothing():
    """Any action, however wrong, either happens or leaves the game exactly as it was."""
    rnd, words = random.Random(9), ["pass", "buy", "bid", "par", "sell", "deal", "road", "village", "upgrade", "slot", "harvest", "pay", "withhold",
                                    "harvester", "buy_harvester", "give", "end", "use", "accept", "refuse", "discard"]
    junk = [None, 0, 1, -1, 3, 10 ** 6, 2.5, True, "TW", "CC", "iron", "c01", "c01-c02", "ipo", {}, [], {"iron": 1}, {"iron": -1}, {"x": 1}, [["a"]], ["c01-c02"],
            [[0, "c01", [0], []]], "1", "1+1"]
    keys = ["n", "co", "good", "at", "from", "par", "bid", "private", "price", "with", "give", "take", "pay", "face", "visits", "prefer", "marker", "phase", "say", "to"]
    tried = 0
    for seed in range(6):
        g, ps = Game(4, seed, rules=R), [Mixed(seed * 7 + k) for k in range(4)]
        while not g.over and len(g.actions) < 1500:
            q = g.question()
            for _ in range(2):
                a = {"do": rnd.choice(words), **{k: rnd.choice(junk) for k in rnd.sample(keys, rnd.randrange(5))}}
                before, h = state(g), g.clone()
                try:
                    h.apply(a)
                except Illegal:
                    eq(state(h), before, f"refused {a} but changed something")
                    tried += 1
                eq(state(g), before, f"a clone shares something with its game ({a})")
            g.apply(ps[q["seat"]].decide(g, q))
    assert tried > 3000, tried


def t_games():
    """Whole games of odd players: nothing crashes, everything always adds up, and they replay exactly."""
    kinds, acts = {}, {}
    for seed in range(int(sys.argv[1]) if len(sys.argv) > 1 else 40):
        n = 3 + seed % 3
        g = Game(n, seed, rules=R)
        mk = (lambda k: Mixed(seed * 11 + k, hoard=k == 1, rush=k)) if seed % 4 else (lambda k: Random(seed * 11 + k))
        play(g, [mk(k) for k in range(n)], check=True)
        for s in g.stats:
            kinds[s["kind"]] = kinds.get(s["kind"], 0) + 1
        for a in g.actions:
            acts[a["do"]] = acts.get(a["do"], 0) + 1
        if seed % 5 == 0:
            eq(state(replay(n, seed, g.actions, rules=R)), state(g), "replay")
    print("   events:", dict(sorted(kinds.items())))
    print("   actions:", dict(sorted(acts.items())))
    if len(sys.argv) > 1 and int(sys.argv[1]) < 30:
        return  # too few games for every rare thing to happen
    for k in ("deal", "harvester_deal", "used", "forced", "forced_sale", "failed", "discard", "president", "import", "gave_up", "phase", "refused"):
        assert kinds.get(k), f"no game had a {k}"
    for k in ("withhold", "upgrade", "slot", "village", "road", "use"):
        assert acts.get(k), f"nobody did {k}"


if __name__ == "__main__":
    for name, f in list(globals().items()):
        if name.startswith("t_"):
            f()
            print("ok", name[2:].replace("_", " "))
    print(N, "checks")
