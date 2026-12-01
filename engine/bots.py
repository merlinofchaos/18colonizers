"""Players. A player has decide(game, question) -> action; game is a copy, so it may be tried on."""
import random

from board import GOODS, LEVELS
from game import PAR_VALUES, Illegal


class Random:
    """Any legal answer. It is for finding crashes, so it tries odd things, including deals."""

    def __init__(self, seed=0):
        self.r = random.Random(seed)

    def decide(self, g, q):
        acts = g.legal()
        if q["kind"] == "operate":
            if self.r.random() < 0.1:
                odd = self.odd(g, q)
                if odd and g.allowed(odd):
                    return odd
            if g.turn["step"] == "trade":
                go = [a for a in acts if a["do"] not in ("buy", "sell")]
                if g.must_build_home(q["co"]):  # head for the home, or a turn would never end
                    c, r = g.co[q["co"]], g.rules.recipes["village"]
                    need = [GOODS[i] for i in range(5) if c.goods[i] < r[i]]
                    go = [a for a in acts if a["do"] == "village" or a["do"] == "buy" and a["good"] in need] or go
                if go and self.r.random() < 0.7:
                    acts = go
        if q["kind"] == "stock" and not g.must_sell(q["seat"]) and self.r.random() < 0.3:
            return {"do": "pass"}
        kinds = sorted({a["do"] for a in acts})  # a kind first, so many edges don't drown out everything else
        k = self.r.choice(kinds)
        return self.r.choice([a for a in acts if a["do"] == k])

    def odd(self, g, q):
        c = g.co[q["co"]]
        others = [o for o in g.co.values() if o.floated and o is not c]
        if not others:
            return None
        o, step = self.r.choice(others), g.turn["step"]
        mine = [i for i in range(5) if c.goods[i]]
        theirs = [i for i in range(5) if o.goods[i]]
        if step == "sell" and any(g.turn["got"]):
            i = self.r.choice([i for i in range(5) if g.turn["got"][i]])
            return {"do": "deal", "with": o.id, "give": {GOODS[i]: 1}, "pay": -self.r.randint(1, max(1, o.cash))}
        if step == "trade" and theirs and self.r.random() < 0.5:
            return {"do": "deal", "with": o.id, "take": {GOODS[self.r.choice(theirs)]: 1}, "pay": self.r.randint(1, max(1, c.cash))}
        if step == "trade" and mine:
            return {"do": "deal", "with": o.id, "give": {GOODS[self.r.choice(mine)]: 1}, "pay": -self.r.randint(1, max(1, o.cash))}
        return None


class Greedy:
    """Sensible and shortsighted: builds toward four settlements, keeps what it needs next, pays what it can.

    Knobs make different characters: rush (1s to want in OR 1), push (how much buying the first of a phase is worth),
    hoard (keeps village goods in OR 1), par (the par it likes), seed (ties, and its taste in corners)."""

    def __init__(self, seed=0, rush=1, push=0, hoard=False, par=None, horizon=5):
        self.r = random.Random(seed)
        self.rush, self.push, self.hoard, self.par, self.horizon = rush, push, hoard, par, horizon
        self.hoarded = {}

    def decide(self, g, q):
        a = getattr(self, "_" + q["kind"])(g, q)
        return a

    # ---- money matters
    def _auction(self, g, q):
        s, i = q["seat"], g.cheapest()
        spare = g.spendable(s, i) - 360  # enough to start something with a friend
        w = g.auc["war"]
        if w is not None:
            n = g.min_bid(w)
            p = g.rules.privates[w]
            return {"do": "bid", "private": w, "bid": n} if n <= g.spendable(s, w) and n <= p["face"] * 1.15 and n <= spare + p["face"] else {"do": "pass"}
        if g.auc["price"][i] <= g.spendable(s, i) and (spare >= g.auc["price"][i] or i < 2):
            return {"do": "buy"}
        for k in range(i + 1, len(g.auc["sold"])):
            n = g.min_bid(k)
            if n <= g.rules.privates[k]["face"] * 1.1 and g.spendable(s, k) - n >= 200 and not g.bid_of(k, s) and self.r.random() < 0.4:
                return {"do": "bid", "private": k, "bid": n}
        if g.auc["passes"] >= g.n - 1 and g.auc["sold"][0] and g.auc["price"][i] <= g.spendable(s, i):
            return {"do": "buy"}
        return {"do": "pass"}

    def _privatepar(self, g, q):
        return {"do": "par", "par": self.par or self.r.choice((60, 65, 70))}

    def _stock(self, g, q):
        s, cash = q["seat"], g.cash[q["seat"]]
        mine = [c for c in g.co.values() if c.president == s]
        if g.must_sell(s):
            k = min((c for c in g.co if g._max_sale(c, s)), key=lambda c: (g.co[c].president == s, g.co[c].last_paid))
            return {"do": "sell", "co": k, "n": 1}
        # leave sinking ships: sell what neither pays nor is ours
        if g.sr > 1:
            for c in g.co.values():
                n = g._max_sale(c.id, s)
                if n and c.president != s and c.floated and c.last_paid == 0 and g.ors_played > 3 and not any(x == (s, c.id) for x in g.srs["sold"]):
                    return {"do": "sell", "co": c.id, "n": n}
        # float what we started
        for c in mine:
            if not c.floated and g.why_not_buy(c.id, s, "ipo") is None:
                return {"do": "buy", "co": c.id, "from": "ipo"}
        # start one we can float, alone or (first round) with help
        fresh = [c for c in g.co.values() if c.par is None]
        share = 6 if g.sr > 1 or cash >= 6 * PAR_VALUES[0] else 4  # one it can float, or (first round) start with help
        if fresh and not any(not c.floated for c in mine) and len(mine) < 3:
            pars = [p for p in PAR_VALUES if share * p + (80 if g.sr > 1 else 0) <= cash and g.why_not_par(fresh[0].id, s, p) is None]
            if pars and (not mine or cash >= 6 * 70 + 100):
                p = self.par if self.par in pars else self.r.choice(pars[-2:])
                c = self.r.choice([c for c in fresh if g.why_not_par(c.id, s, p) is None] or fresh)
                if g.why_not_par(c.id, s, p) is None:
                    return {"do": "par", "co": c.id, "par": p}
        # the best yield, or help something float
        best = None
        for c in g.co.values():
            for src in ("ipo", "pool"):
                if (s, c.id) in g.srs["sold"] or g.why_not_buy(c.id, s, src) is not None:
                    continue
                cost = c.par if src == "ipo" else g.price(c.id)
                if cash - cost < (100 if mine and g.sr > 1 else 0):
                    continue
                value = (c.last_paid + (2 if c.president == s else 0) + (4 if not c.floated and c.ipo <= 7 else 1 if g.sr == 1 else 0)) / cost
                if value > 0.02 and (best is None or value > best[0]):
                    best = (value, {"do": "buy", "co": c.id, "from": src})
        return best[1] if best else {"do": "pass"}

    def _consent(self, g, q):
        if q["deal"] == "private":
            return {"do": "accept" if q["price"] >= 1.5 * g.rules.privates[q["private"]]["face"] else "refuse"}
        if q["deal"] == "harvester":
            h = next(h for h in g.rules.harvesters if h["phase"] == q["phase"])
            return {"do": "accept" if len(g.co[q["with"]].harvesters) > 1 and q["price"] >= 1.2 * h["price"] else "refuse"}
        o = g.co[q["with"]]  # we give `take` and get `give`
        gain = sum(n * g.sell_price(i) for i, n in enumerate(q["give"])) - sum(n * min(g.buy_price(i), 45) for i, n in enumerate(q["take"])) + q["pay"]
        room = sum(o.goods) + sum(q["give"]) - sum(q["take"]) <= g.storage()
        return {"do": "accept" if gain >= 5 and room and o.cash + min(0, q["pay"]) >= 100 else "refuse"}

    def _discard(self, g, q):
        hs = g.co[q["co"]].harvesters
        return {"do": "discard", "n": min(range(len(hs)), key=lambda k: g.rules.harvesters[hs[k][0]]["price"])}

    def _forced(self, g, q):
        opts = g.forced_sales(q["co"], q["seat"])
        short = g.rules.harvesters[q["harvester"]]["price"] - g.co[q["co"]].cash - g.cash[q["seat"]]
        # something we aren't president of first, and no more than needed
        cid, m = min(opts, key=lambda o: (g.co[o[0]].president == q["seat"], g.price(o[0])))
        return {"do": "sell", "co": cid, "n": min(m, max(1, -(-short // max(1, g.price(cid)))))}

    # ---- operating
    def _operate(self, g, q):
        cid, t = q["co"], g.turn
        return getattr(self, "_" + t["step"])(g, cid, g.co[cid], t)

    def want(self, g, cid):
        """What to build next: (kind, place) or None. Roads only lead to a village site or an open slot."""
        b, geo = g.board, g.rules.geo
        worth = lambda c: sum(g.sell_price(x) for x in b.goods_at(c))
        if not g.has_home(cid):
            slots = g.slot_sites(cid)
            if slots:
                return "slot", max(slots, key=lambda c: (b.sites[c][0], worth(c)))
            spots = g.village_sites(cid)
            return ("village", self.pick_home(g, spots)) if spots else None
        if g.free_marker(cid):
            spots, slots = g.village_sites(cid), g.slot_sites(cid)
            if slots and (not spots or g.phase_number() >= 2):
                return "slot", max(slots, key=lambda c: (b.sites[c][0], worth(c)))
            if spots:
                return "village", max(spots, key=worth)
            road = self.road_toward(g, cid)
            if road:
                return "road", road
        ups = [c for c in g.upgrade_sites(cid) if cid in b.sites[c][1]] or [c for c in g.upgrade_sites(cid) if g.free_marker(cid)]
        if ups:
            c = max(ups, key=worth)
            return LEVELS[b.sites[c][0] + 1], c
        road = self.road_toward(g, cid)
        return ("road", road) if road else None

    def pick_home(self, g, spots):
        geo, b = g.rules.geo, g.board

        def value(c):
            goods = b.goods_at(c)
            v = sum(g.sell_price(x) for x in goods) + (25 if {0, 1} <= set(goods) else 0)
            room = sum(1 for d in geo.adj[c] for e in geo.adj[d] if e != c and g.board.free_corner(e))
            return v + 3 * room + 8 * self.r.random()
        return max(spots, key=value)

    def road_toward(self, g, cid):
        """The first road on the way to the best site within three roads."""
        b, geo = g.board, g.rules.geo
        from board import edge
        best = None
        start = [c for c in b.reach(cid) if not b.blocks(cid, c)]
        have, seen = set(b.reach(cid)), {c: (0, None) for c in start}
        todo = list(start)
        while todo:
            c = todo.pop(0)
            n, first = seen[c]
            if n and c not in have:
                v = None
                if b.free_corner(c):
                    v = sum(g.sell_price(x) for x in b.goods_at(c))
                elif c in b.sites and cid not in b.sites[c][1] and b.open_slot(c):
                    v = 1.3 * sum(g.sell_price(x) for x in b.goods_at(c))
                if v is not None and (best is None or v / n > best[0]):
                    best = (v / n, first)
            if n == 3 or (n and b.blocks(cid, c)):
                continue
            for d in geo.adj[c]:
                e = edge(c, d)
                if e in b.roads or d in seen:
                    continue
                seen[d] = (n + 1, first or e)
                todo.append(d)
        return best[1] if best else None

    def cost(self, g, c, kind):
        n = 0
        for i, q in enumerate(g.rules.recipes[kind]):
            for k in range(max(0, q - c.goods[i])):
                n += g.rules.pay[g.rung[i]] if k < g.stock[i] else g.rules.imports
        return n

    def cheaper(self, g, cid, c):
        b = g.board
        opts = [("slot", x, g.rules.fees[b.sites[x][0]]) for x in g.slot_sites(cid)]
        opts += [("village", x, self.cost(g, c, "village")) for x in g.village_sites(cid)[:1]]
        opts += [("road", x, self.cost(g, c, "road")) for x in b.road_spots(cid)[:1]]
        opts += [(LEVELS[b.sites[x][0] + 1], x, self.cost(g, c, LEVELS[b.sites[x][0] + 1])) for x in g.upgrade_sites(cid)]
        opts = [o for o in opts if o[2] <= c.cash]
        return min(opts, key=lambda o: o[2])[:2] if opts else None

    def next_needs(self, g, cid):
        """Goods worth keeping for the next build."""
        w = self.want(g, cid)
        if w is None or w[0] == "slot":
            return [0] * 5
        return list(g.rules.recipes[w[0]])

    def spare(self, g, cid):
        """What the treasury should keep back for a harvester it must have."""
        c = g.co[cid]
        return 0 if c.harvesters else g.rules.harvesters[g.on_sale()]["price"]

    def _trade(self, g, cid, c, t):
        w = None if t["built"] else self.want(g, cid)
        if w and not c.harvesters and g.has_home(cid) and w[0] != "slot" and self.cost(g, c, w[0]) > c.cash:
            w = self.cheaper(g, cid, c)  # anything, rather than go bankrupt for doing nothing
        if w:
            kind, at = w
            if kind == "slot":
                fee = g.rules.fees[g.board.sites[at][0]]
                if c.cash >= fee:
                    return {"do": "slot", "at": at}
            else:
                r = g.rules.recipes[kind]
                cost, short = 0, None
                for i, n in enumerate(r):
                    for k in range(max(0, n - c.goods[i])):
                        cost += g.rules.pay[g.rung[i]] if k < g.stock[i] else g.rules.imports
                        short = i if short is None else short
                home = not g.has_home(cid)
                if c.cash >= cost and (home or c.cash - cost >= self.spare(g, cid) or not c.harvesters):
                    if short is not None:
                        a = {"do": "buy", "good": GOODS[short], "n": 1}
                        if g.allowed(a):
                            return a
                    else:
                        if self.hoard and g.ors_played == 1 and kind == "village":
                            for i in (4, 3, 2):
                                if sum(c.goods) < 3 + g.storage() and c.goods[i] < 3 and g.stock[i] and c.cash > 320:
                                    return {"do": "buy", "good": GOODS[i], "n": 1}
                        rest = [c.goods[i] - r[i] for i in range(5)]
                        for i in range(5):
                            a = {"do": "sell", "good": GOODS[i], "n": 1}
                            if rest[i] > 0 and sum(rest) > g.storage() and g.allowed(a):
                                return a
                        return {"do": kind if kind in ("road", "village") else "upgrade", "at": at}
        if c.harvesters and g.has_home(cid):
            need = self.next_needs(g, cid) if t["built"] else [0] * 5
            pref = {GOODS[i]: g.sell_price(i) + (15 if need[i] > c.goods[i] else 0) for i in range(5)}
            a = {"do": "harvest", "prefer": pref}
            if g.board.best_harvest(cid, g.harv_xy(cid), [pref[x] for x in GOODS], g.opt["visit_must_harvest"]):
                return a
        # nothing to harvest: sell what won't be needed
        need = self.next_needs(g, cid)
        for i in range(5):
            if c.goods[i] > need[i] and not (self.hoard and g.ors_played == 1):
                a = {"do": "sell", "good": GOODS[i], "n": 1}
                if (g.opt["trade_after_build"] or not t["built"]) and g.allowed(a):
                    return a
        return {"do": "pay"}

    def _sell(self, g, cid, c, t):
        need = self.next_needs(g, cid)
        over = sum(c.goods) - g.storage()
        order = sorted((i for i in range(5) if min(t["got"][i], c.goods[i])), key=lambda i: -g.sell_price(i))
        for i in order:
            if c.goods[i] > need[i] or over > 0 and c.goods[i] > 0 and sum(min(c.goods[k], need[k]) for k in range(5)) > g.storage():
                return {"do": "sell", "good": GOODS[i], "n": 1}
        if t["sold"] == 0 and order:  # something, so there is a dividend
            return {"do": "sell", "good": GOODS[order[0]], "n": 1}
        price = g.rules.harvesters[g.on_sale()]["price"]
        if t["sold"] and self.gain(g, cid) and c.cash < price <= c.cash + 2 * t["sold"]:
            return {"do": "withhold"}
        return {"do": "pay"}

    def gain(self, g, cid):
        """More income an OR from the harvester on sale, with the best face: (extra, face), or None if it doesn't pay."""
        c, i = g.co[cid], g.on_sale()
        h, w, must = g.rules.harvesters[i], [g.sell_price(x) for x in range(5)], g.opt["visit_must_harvest"]
        if g.why_not_harvester(cid) and "limit" in g.why_not_harvester(cid):
            return None
        worth = lambda hs: sum(w[g.board.tiles[x]] for v in g.board.best_harvest(cid, hs, w, must) for x in v[2]) + sum(w[b] for v in g.board.best_harvest(cid, hs, w, must) for b in v[3])
        now, best = worth(g.harv_xy(cid)), None
        for f, xy in zip(h["faces"], h["xy"]):
            keep = [x for x, (k, _) in zip(g.harv_xy(cid), c.harvesters) if not (i > g.phase and g.rules.harvesters[k]["phase"] == h["rusts"])]
            e = worth(keep + [xy]) - now
            if best is None or e > best[0]:
                best = (e, f)
        extra = best[0] * self.horizon - h["price"] + (self.push if i > g.phase else 0)
        return best if extra > 0 else None

    def _buy(self, g, cid, c, t):
        h = g.rules.harvesters[g.on_sale()]
        if g.why_not_harvester(cid) is None:
            if not c.harvesters:
                best = self.gain(g, cid)
                return {"do": "harvester", "face": best[1] if best else h["faces"][-1]}
            early = g.ors_played == 1 and len(c.harvesters) < self.rush
            best = self.gain(g, cid)
            if c.cash >= h["price"] and (best or early):
                return {"do": "harvester", "face": best[1] if best else h["faces"][-1]}
        over = sum(c.goods) - g.storage()
        if over > 0:
            need = self.next_needs(g, cid)
            i = min((i for i in range(5) if c.goods[i]), key=lambda i: (c.goods[i] <= need[i], g.sell_price(i)))
            return {"do": "give", "good": GOODS[i], "n": 1}
        return {"do": "end"}


def play(g, players, limit=60000, check=False):
    """Run a game. A player whose answer is illegal is told by the exception: the bots shouldn't ever be."""
    n = 0
    while not g.over:
        q = g.question()
        a = players[q["seat"]].decide(g, q)
        g.apply(a)
        if check:
            g.check()
        n += 1
        if n > limit:
            raise RuntimeError("too many actions: " + str(q))
    return g


class Mixed:
    """Greedy, but one answer in `odd` is random. Gets deep into games and still does strange things there."""

    def __init__(self, seed=0, odd=0.15, **knobs):
        self.a, self.b, self.r, self.odd = Greedy(seed, **knobs), Random(seed + 1), random.Random(seed + 2), odd

    def decide(self, g, q):
        if self.r.random() >= self.odd:
            a = self.a.decide(g, q)
            if a["do"] not in ("buy", "sell") or g.allowed(a):
                return a
        return self.b.decide(g, q)
