"""The island: corners, edges, who is connected to what, and the best harvest. No money here."""
import itertools
from functools import lru_cache

GOODS = ("brick", "lumber", "bread", "iron", "gold")
LEVELS = ("village", "town", "city")


class Geometry:
    """19 hexes in rows of 3-4-5-4-3. Corners are c01.., edges are pairs of corners written c01-c02."""

    def __init__(self, rows):
        self.hexes = [(2 * i - (w - 1), r) for r, w in enumerate(rows) for i in range(w)]
        offsets = ((0, -2), (1, -1), (1, 1), (0, 2), (-1, 1), (-1, -1))
        touch, adj = {}, {}
        for n, (x, y) in enumerate(self.hexes):
            cs = [(x + a, 3 * y + b) for a, b in offsets]
            for i, c in enumerate(cs):
                touch.setdefault(c, set()).add(n)
                d = cs[(i + 1) % 6]
                adj.setdefault(c, set()).add(d)
                adj.setdefault(d, set()).add(c)
        order = sorted(touch, key=lambda c: (c[1], c[0]))
        name = {c: f"c{i + 1:02}" for i, c in enumerate(order)}
        self.corners = tuple(name[c] for c in order)
        self.touch = {name[c]: tuple(sorted(touch[c])) for c in order}
        self.adj = {name[c]: tuple(sorted(name[d] for d in adj[c])) for c in order}
        self.edges = tuple(sorted({edge(c, d) for c in self.corners for d in self.adj[c]}))
        self.coast = tuple(c for c in self.corners if len(self.touch[c]) < 3)


def edge(a, b):
    return f"{min(a, b)}-{max(a, b)}"


def ends(e):
    return e.split("-")


class Board:
    """Pieces on the island. sites: corner -> [level, [company, ...]]; a level-L site has L+1 slots."""

    def __init__(self, geo, tiles):
        self.geo, self.tiles = geo, tuple(tiles)  # tiles[hex] = index of its good
        self.sites, self.roads = {}, set()
        self.robber = None  # the hex the robber stands on, or None: off the island

    def clone(self):
        b = Board(self.geo, self.tiles)
        b.sites = {k: [v[0], list(v[1])] for k, v in self.sites.items()}
        b.roads = set(self.roads)
        b.robber = self.robber
        return b

    def hexes_at(self, corner):
        """The hexes a settlement here can work: all it touches, but the robber's."""
        return tuple(h for h in self.geo.touch[corner] if h != self.robber)

    def goods_at(self, corner):
        return tuple(self.tiles[h] for h in self.geo.touch[corner])

    def markers(self, co):
        return [c for c, s in self.sites.items() if co in s[1]]

    def open_slot(self, corner):
        s = self.sites[corner]
        return len(s[1]) < s[0] + 1

    def blocks(self, co, corner):
        return corner in self.sites and co not in self.sites[corner][1] and not self.open_slot(corner)

    def reach(self, co, start=None):
        """Corners reached along roads from the company's settlements (or from one). A blocked one is an end."""
        seen = set(self.markers(co) if start is None else [start])
        todo = list(seen)
        while todo:
            c = todo.pop()
            if self.blocks(co, c):
                continue
            for d in self.geo.adj[c]:
                if d not in seen and edge(c, d) in self.roads:
                    seen.add(d)
                    todo.append(d)
        return seen

    def road_spots(self, co):
        out = set()
        for c in self.reach(co):
            if not self.blocks(co, c):
                out.update(edge(c, d) for d in self.geo.adj[c] if edge(c, d) not in self.roads)
        return sorted(out)

    def free_corner(self, c):
        return c not in self.sites and all(d not in self.sites for d in self.geo.adj[c])

    def components(self, co):
        left, out = set(self.markers(co)), []
        while left:
            r = self.reach(co, next(iter(sorted(left)))) & left
            out.append(sorted(r))
            left -= r
        return out

    # ---- harvesting
    def best_harvest(self, co, harvesters, weights, must_harvest=True):
        """harvesters: [N, ...], each working up to N settlement-hex pairs. The most valuable goods by `weights`, as a
        list of visits.

        A visit is (harvester, corner, [hexes], [bonus goods]). Exact for linear weights: at a settlement it is always
        best to take its most valuable hexes first, so only the counts per harvester have to be searched."""
        best = (0, ())
        comps = self.components(co)
        hs = list(range(len(harvesters)))
        if not comps or not hs:
            return []
        for where in itertools.product(range(len(comps)), repeat=len(hs)):
            total, plan = 0, ()
            for k, comp in enumerate(comps):
                mine = [h for h in hs if where[h] == k]
                if mine:
                    v, p = self._component(comp, mine, harvesters, weights, must_harvest)
                    total, plan = total + v, plan + p
            if total > best[0]:
                best = (total, plan)
        return [list(v) for v in best[1]]

    def _component(self, comp, mine, harvesters, weights, must):
        info = []
        for c in comp:
            hexes = sorted(self.hexes_at(c), key=lambda h: -weights[self.tiles[h]])
            info.append((c, hexes, self.sites[c][0]))
        n = len(mine)

        @lru_cache(maxsize=None)
        def go(i, rs):
            if i == len(info):
                return 0, ()
            best = go(i + 1, rs)
            c, hexes, level = info[i]
            # how many hexes each harvester works here: None is no visit
            for ks in itertools.product(*[_counts(rs[j], len(hexes)) for j in range(n)]):
                used = sum(k or 0 for k in ks)
                if used == 0 or used > len(hexes):
                    continue
                r2 = tuple(r - (k or 0) for r, k in zip(rs, ks))
                # every visiting harvester should have one of the best hexes for its bonus: first picks in order, then extras
                takes = [[] for _ in ks]
                deck = list(hexes[:used])
                for j, k in enumerate(ks):
                    if k:
                        takes[j].append(deck.pop(0))
                for j, k in enumerate(ks):
                    while k and len(takes[j]) < k:
                        takes[j].append(deck.pop(0))
                value, plan = 0, []
                for j, k in enumerate(ks):
                    if k is None:
                        continue
                    src = takes[j] or hexes
                    top = max((self.tiles[h] for h in src), key=lambda g: weights[g])
                    bonus = [top] * level
                    value += sum(weights[self.tiles[h]] for h in takes[j]) + sum(weights[g] for g in bonus)
                    plan.append((mine[j], c, tuple(takes[j]), tuple(bonus)))
                rest = go(i + 1, r2)
                if value + rest[0] > best[0]:
                    best = (value + rest[0], tuple(plan) + rest[1])
            return best

        return go(0, tuple(harvesters[h] for h in mine))

    def check_harvest(self, co, harvesters, visits, must_harvest=True):
        """Why these visits aren't legal, or None; and the goods they give."""
        out, worked, seen = [0] * 5, set(), set()
        used = {}
        where = {c: k for k, comp in enumerate(self.components(co)) for c in comp}
        comp_of = {}
        for v in visits:
            try:
                h, c, hexes, bonus = v
                hexes, bonus = list(hexes), list(bonus)
            except (TypeError, ValueError):
                return "a visit is [harvester, corner, [hexes], [bonus goods]]", None
            if not isinstance(h, int) or not 0 <= h < len(harvesters):
                return f"there is no harvester {h}", None
            if c not in where:
                return f"it has no settlement at {c}", None
            if (h, c) in seen:
                return f"harvester {h} visits {c} twice", None
            seen.add((h, c))
            if comp_of.setdefault(h, where[c]) != where[c]:
                return f"harvester {h} visits settlements that aren't connected", None
            if not hexes:
                return f"harvester {h} must work a hex at {c}", None
            for x in hexes:
                if x not in self.geo.touch[c]:
                    return f"hex {x} isn't at {c}", None
                if x == self.robber:
                    return f"hex {x} is under the robber and produces nothing", None
                if (c, x) in worked:
                    return f"hex {x} is worked twice from {c}", None
                worked.add((c, x))
                out[self.tiles[x]] += 1
            used[h] = used.get(h, 0) + len(hexes)
            made = {self.tiles[x] for x in hexes}
            if len(bonus) > self.sites[c][0] or any(g not in made for g in bonus):
                return f"the bonus at {c} is wrong", None
            for g in bonus:
                out[g] += 1
        for h in used:
            if used[h] > harvesters[h]:
                return f"harvester {h} works {used[h]} hexes, more than its {harvesters[h]}", None
        return None, out


def _counts(r, hexes):
    """How many hexes a harvester with r works left may work at a settlement: None is no visit."""
    return (None,) + tuple(range(1, min(hexes, r) + 1))


def scarcity(tiles):
    """How rare each good is on this island: 1 is average, more is rarer."""
    n = [max(1, tiles.count(g)) for g in range(5)]
    mean = sum(n) / 5
    return [mean / x for x in n]


def growth(board, corner):
    """Village sites two roads from a corner, the most hexes first: where a company at home there could build next."""
    geo = board.geo
    far = {e for d in geo.adj[corner] if d not in board.sites for e in geo.adj[d] if e != corner and board.free_corner(e)}
    return sorted(far, key=lambda c: (-len(geo.touch[c]), c))


def site_value(board, corner, prices):
    """What a village there is worth an OR: a good from every hex, at its price, more for a rare one."""
    rare = scarcity(board.tiles)
    return sum(prices[x] * rare[x] for x in board.goods_at(corner))


def home_value(board, corner, prices):
    """That, and the two best places to grow to. Goods of different kinds can be built with, two of a kind less often."""
    goods = board.goods_at(corner)
    next_ = sorted((site_value(board, c, prices) for c in growth(board, corner)), reverse=True)[:2]
    return site_value(board, corner, prices) + (6 if len(set(goods)) > 1 else 0) + (12 if {0, 1} <= set(goods) else 0) + 0.25 * sum(next_)
