"""18Colonizers, the rules. Everything is in rules-draft.md; numbers come from data/*.json.

A game asks one question at a time: question() says which seat must decide and what kind of decision it is, legal() lists
concrete answers (examples where the range is open, as for bids and deals), and apply(action) does it or raises Illegal
with the reason, having changed nothing. A game is its seed, its options and its list of actions, and replays exactly.
"""
import copy
import json
import random
from pathlib import Path

from board import GOODS, LEVELS, Board, Geometry, edge, ends

DATA = Path(__file__).resolve().parent.parent / "data"
PAR_VALUES = (65, 70, 75, 80, 90, 100)

# Choices the draft marks [CHECK] or leaves unsaid. The value is what the rules draft or the Tabletop Simulator mod does now.
OPTIONS = {
    "strict_limits": True,       # 60% and the certificate limit refuse a purchase (the mod only warns)
    "one_hex_homes": True,       # homes may be on coast corners touching one hex
    "visit_must_harvest": True,  # each settlement a harvester visits must give a hex
    "limit_before": True,        # the harvester limit is checked before a purchase rusts anything
    "discards_to_bank": False,   # discarded harvesters go back on sale
    "failed_to_bank": False,     # a failed company's harvesters go back on sale
    "trade_after_build": False,  # True: trading stays open until the harvest
    "rebuy_same_round": False,   # True: a player may buy back a company they sold this stock round
    "must_sell_down": True,      # a player over the certificate limit must sell before passing or buying
    "roads_per_build": 2,        # roads in one build, for one brick and one lumber together
    "max_ors": 80,               # a game that is still going then is stopped, and says so
}
MAX_OFFERS = 8  # in one company turn, so a game can't be stalled


class Illegal(Exception):
    pass


def load(name):
    return json.loads((DATA / f"{name}.json").read_text())


class Rules:
    """The data files, read once. `changes` overrides numbers, e.g. {"stock": [5,5,5,5,5]}."""

    def __init__(self, changes=None):
        ch = changes or {}
        co, hv, pv, mk, gd, isl = (load(n) for n in ("companies", "harvesters", "privates", "market", "goods", "island"))
        self.companies = [c["id"] for c in co["companies"]]
        self.names = {c["id"]: c["name"] for c in co["companies"]}
        self.markers = co["markers"]
        self.harvesters = copy.deepcopy(hv["harvesters"])
        for h in self.harvesters:
            h["xy"] = [tuple(int(n) for n in (f.split("+") + ["0"])[:2]) for f in h["faces"]]
        for i, n in enumerate(ch.get("copies", ())):
            self.harvesters[i]["count"] = n
        self.privates = pv["privates"]
        g = mk["goods"]
        self.receive, self.pay, self.imports = g["receive"], g["pay"], ch.get("import", g["import"])
        self.rise, self.fall = ch.get("rise", g["riseBelow"]), ch.get("fall", g["fallAbove"])
        # at the extremes a price moves two steps. None: it doesn't
        self.rise2, self.fall2 = ch.get("rise2", g["riseTwoAt"]), ch.get("fall2", g["fallTwoFrom"])
        self.exports = ch.get("exports", g["exports"])
        assert [x["id"] for x in gd["goods"]] == list(GOODS)
        self.tiles = ch.get("tiles", [x["tiles"] for x in gd["goods"]])
        self.start = ch.get("start", [x["start"] for x in gd["goods"]])
        self.stock = ch.get("stock", [x["stock"] for x in gd["goods"]])
        self.recipes = {k: [v.get(x, 0) for x in GOODS] for k, v in gd["recipes"].items()}
        self.fees = [gd["slotFee"][x] for x in LEVELS]
        # how many there are of each level; a town that becomes a city goes back to the supply. None: no limit
        self.pieces = ch.get("pieces", [None, gd["pieces"]["town"], gd["pieces"]["city"]])
        self.storage = ch.get("storage")
        self.bank = ch.get("bank", mk["bank"])
        self.players = {int(k): v for k, v in mk["players"].items()}
        self.geo = Geometry(isl["rows"])
        # the stock market: (row, col) -> (value, yellow); col -1 is bankrupt
        self.cells, self.par_cell = {}, {}
        for r, line in enumerate(mk["stock"]["rows"]):
            if r in mk["stock"]["bankruptRows"]:
                self.cells[(r, -1)] = (0, False)
            for c, word in enumerate(line.split()):
                v = int(word.rstrip("py"))
                self.cells[(r, c)] = (v, "y" in word)
                if "p" in word:
                    self.par_cell[v] = (r, c)
        assert tuple(sorted(self.par_cell)) == PAR_VALUES
        # what a company must have built to enter the high prices. None in the list: no limits
        self.ceilings = ch.get("ceilings", mk["stock"]["ceilings"])

    def ceiling(self, levels):
        """The first limit that a company with markers at these levels (0 village, 1 town, 2 city) doesn't meet, or None."""
        for c in self.ceilings:
            if sum(x >= 2 for x in levels) < c["cities"] or sum(x >= 1 for x in levels) < c["towns"] or len(levels) < c["all"]:
                return c
        return None

    def may_enter(self, at, levels):
        c = self.ceiling(levels)
        return c is None or self.cells[at][0] < c["from"]

    def moved(self, at, steps, levels=None):
        """Where a token ends. A step up or right into a price the company may not enter isn't taken, nor any after it."""
        for _ in range(abs(steps)):
            r, c = at
            if steps > 0:
                to = (r, c + 1) if (r, c + 1) in self.cells else (r - 1, c) if (r - 1, c) in self.cells else at
                if levels is not None and not self.may_enter(to, levels):
                    break
                at = to
            else:
                at = (r, c - 1) if (r, c - 1) in self.cells else (r + 1, c) if (r + 1, c) in self.cells else at
        return at

    def price_steps(self, stock):
        """How far a good's price moves at the end of an operating round, with this many left."""
        if stock < self.rise:
            return 2 if self.rise2 is not None and stock <= self.rise2 else 1
        if stock > self.fall:
            return -2 if self.fall2 is not None and stock >= self.fall2 else -1
        return 0

    @staticmethod
    def paid_out(total):
        return total // 10 * 10

    @staticmethod
    def steps(paid, price):
        return -1 if paid <= 0 else 2 if paid >= 2 * price else 1 if paid >= price else 0


class Company:
    def __init__(self, cid):
        self.id = cid
        self.reset()

    def reset(self):
        self.par = self.cell = self.president = None
        self.rank = 0
        self.floated = False
        self.cash, self.ipo, self.pool = 0, 10, 0
        self.goods = [0] * 5
        self.harvesters = []  # [harvester index, face index]
        self.privates = []
        self.last_paid = 0
        self.operated = False


class Game:
    def __init__(self, players=4, seed=0, options=None, changes=None, rules=None):
        self.rules = rules or Rules(changes)
        self.seed, self.n = seed, players
        self.opt = {**OPTIONS, **(options or {})}
        rng = random.Random(seed)
        tiles = [g for g, k in enumerate(self.rules.tiles) for _ in range(k)]
        rng.shuffle(tiles)
        self.board = Board(self.rules.geo, tiles)
        self.cash = [self.rules.players[players]["cash"]] * players
        self.bank = self.rules.bank - sum(self.cash)
        self.cert_limit = self.rules.players[players]["certLimit"]
        self.co = {c: Company(c) for c in self.rules.companies}
        self.shares = {c: [0] * players for c in self.rules.companies}  # in tens of percent
        self.private_owner = {i: None for i in range(len(self.rules.privates))}  # seat, company id, or "closed"
        self.stock = list(self.rules.stock)
        self.rung = [self.rules.receive.index(p) for p in self.rules.start]
        self.left = [h["count"] for h in self.rules.harvesters]
        self.phase = 0  # index into harvesters
        self.ors_played = self.or_in_set = self.set_ors = self.sr = 0
        self.broke = self.over = self.stopped = False
        self.colonized = None  # "set": every town and city is out, and this set is being finished; "last": the stock round and set after it
        self.next_rank = 1
        self.priority = rng.randrange(players)
        self.pending = []  # questions that interrupt: discard, consent, forced, privatepar
        self.turn = None   # the operating company's turn
        self.queue_done = False
        self.log, self.actions, self.stats = [], [], []
        self.mode = "auction"
        self.auc = {"price": [p["face"] for p in self.rules.privates], "sold": [False] * len(self.rules.privates),
                    "bids": [[] for _ in self.rules.privates], "passes": 0, "war": None, "seat": self.priority, "resume": self.priority,
                    "last": None}

    def clone(self):
        g = copy.copy(self)
        g.board = self.board.clone()
        for k in ("cash", "stock", "rung", "left"):
            setattr(g, k, list(getattr(self, k)))
        g.co = {}
        for k, c in self.co.items():
            d = copy.copy(c)
            d.goods, d.harvesters, d.privates = list(c.goods), [list(h) for h in c.harvesters], list(c.privates)
            g.co[k] = d
        g.shares = {k: list(v) for k, v in self.shares.items()}
        g.private_owner = dict(self.private_owner)
        g.pending, g.turn, g.auc = copy.deepcopy(self.pending), copy.deepcopy(self.turn), copy.deepcopy(self.auc)
        g.log, g.actions, g.stats = list(self.log), list(self.actions), list(self.stats)
        if hasattr(self, "srs"):
            g.srs = copy.deepcopy(self.srs)
        return g

    # ------------------------------------------------------------ small things
    def say(self, text):
        self.log.append(text)

    def event(self, kind, **kw):
        self.stats.append({"kind": kind, "or": self.ors_played, "sr": self.sr, "phase": self.phase_number(), **kw})

    def or_name(self):
        """OR 23 (10.3) is the 23rd of the game, the 3rd since stock round 10."""
        return f"OR {self.ors_played} ({self.sr}.{self.or_in_set})"

    def phase_number(self):
        return self.rules.harvesters[self.phase]["phase"]

    def color(self):
        return self.rules.harvesters[self.phase]["color"]

    def limit(self):
        return self.rules.harvesters[self.phase]["limit"]

    def storage(self):
        s = self.rules.storage
        return s[("yellow", "green", "brown").index(self.color())] if s else self.rules.harvesters[self.phase]["storage"]

    def levels(self, cid):
        """The level of each settlement the company has a marker in, anyone's."""
        return [self.board.sites[m][0] for m in self.board.markers(cid)]

    def moved(self, cid, steps):
        return self.rules.moved(self.co[cid].cell, steps, self.levels(cid))

    def price(self, cid):
        return self.rules.cells[self.co[cid].cell][0]

    def sell_price(self, g):
        return self.rules.receive[self.rung[g]]

    def buy_price(self, g):
        return self.rules.pay[self.rung[g]] if self.stock[g] > 0 else self.rules.imports

    def from_bank(self, seat=None, cid=None, n=0):
        """n > 0: the bank pays; n < 0: it is paid."""
        self.bank -= n
        if seat is not None:
            self.cash[seat] += n
        if cid is not None:
            self.co[cid].cash += n
        if self.bank <= 0 and not self.broke:
            self.broke = True
            self.say("The bank has broken.")
            self.event("bank_broke")

    def certs(self, seat):
        n = sum(1 for i, o in self.private_owner.items() if o == seat and isinstance(o, int))
        for cid, c in self.co.items():
            if c.cell is None or not self.rules.cells[c.cell][1]:
                n += self.shares[cid][seat] - (c.president == seat)
        return n

    def worth(self, seat):
        return self.cash[seat] + sum(self.shares[c][seat] * self.price(c) for c in self.co if self.co[c].cell is not None)

    def harv_xy(self, cid):
        return [self.rules.harvesters[i]["xy"][f] for i, f in self.co[cid].harvesters]

    def has_home(self, cid):
        return any(cid in s[1] for s in self.board.sites.values())

    def on_sale(self):
        return next(i for i, n in enumerate(self.left) if n > 0 or self.rules.harvesters[i].get("unlimited"))

    def village_cost(self, cid, extra=(0,) * 5, stock=None):
        """What a village would still cost, after `extra` more goods (stock: what the market holds by then)."""
        stock, cost = stock or self.stock, 0
        for g, q in enumerate(self.rules.recipes["village"]):
            short = max(0, q - self.co[cid].goods[g] - extra[g])
            there = min(short, max(0, stock[g]))
            cost += there * self.rules.pay[self.rung[g]] + (short - there) * self.rules.imports
        return cost

    def home_sites(self, cid):
        ok = [c for c in self.rules.geo.coast if self.board.free_corner(c)]
        if not self.opt["one_hex_homes"]:
            ok = [c for c in ok if len(self.rules.geo.touch[c]) > 1]
        return ok

    def must_build_home(self, cid):
        return not self.has_home(cid) and not self.turn["built"] and bool(self.home_sites(cid)) and self.co[cid].cash >= self.village_cost(cid)

    def strands(self, cid, cash, extra=(0,) * 5, from_stock=False):
        if not (self.turn and self.turn["co"] == cid and self.must_build_home(cid)):
            return False
        stock = [s - e for s, e in zip(self.stock, extra)] if from_stock else self.stock
        return self.co[cid].cash + cash < self.village_cost(cid, extra, stock)

    def successor(self, cid, seat, minimum):
        best, n = None, max(1, minimum)
        for k in range(1, self.n):
            s = (seat + k) % self.n
            if self.shares[cid][s] > n:
                best, n = s, self.shares[cid][s]
        return best

    def order(self):
        cs = [c for c in self.co.values() if c.floated and c.cell is not None and c.cell[1] >= 0]
        return sorted(cs, key=lambda c: (-self.price(c.id), -c.cell[1], c.cell[0], c.rank))

    def place_token(self, cid, cell):
        c = self.co[cid]
        if cell != c.cell:
            c.cell, c.rank = cell, self.next_rank
            self.next_rank += 1

    # ------------------------------------------------------------ the question
    def question(self):
        if self.over:
            return None
        if self.pending:
            return self.pending[0]
        if self.mode == "auction":
            return {"seat": self.auc["seat"], "kind": "auction"}
        if self.mode == "sr":
            return {"seat": self.srs["seat"], "kind": "stock"}
        return {"seat": self.co[self.turn["co"]].president, "kind": "operate", "co": self.turn["co"]}

    def apply(self, action):
        """Do it, or raise Illegal and leave the game as it was."""
        q = self.question()
        if q is None:
            raise Illegal("the game is over")
        if not isinstance(action, dict) or not isinstance(action.get("do"), str):
            raise Illegal('an action looks like {"do": "pass"}')
        f = getattr(self, f"_{q['kind']}_{action['do']}", None)
        if f is None:
            raise Illegal(f"{action['do']} isn't possible now")
        try:
            f(action, q)  # each checks everything before it changes anything
        except (KeyError, TypeError, ValueError, IndexError, AttributeError) as e:
            raise Illegal(f"malformed {action['do']}: {type(e).__name__} {e}") from e
        self.actions.append(action)

    # ------------------------------------------------------------ the auction (1830's)
    def cheapest(self):
        return next((i for i, s in enumerate(self.auc["sold"]) if not s), None)

    def bid_of(self, i, seat):
        return next((n for s, n in self.auc["bids"][i] if s == seat), 0)

    def spendable(self, seat, i):
        return self.cash[seat] - sum(self.bid_of(k, seat) for k in range(len(self.rules.privates)) if k != i)

    def min_bid(self, i):
        b = self.auc["bids"][i]
        return (max(n for _, n in b) if b else self.auc["price"][i]) + 5

    def _take_private(self, i, seat, n):
        p = self.rules.privates[i]
        self.auc["sold"][i], self.auc["bids"][i] = True, []
        self.from_bank(seat=seat, n=-n)
        self.private_owner[i] = seat
        self.say(f"Seat {seat} gets {p['name']} for ${n}.")
        self.event("private", private=i, seat=seat, price=n)
        if "share" in p:
            self.shares[p["share"]][seat] += 1
            self.co[p["share"]].ipo -= 1
        if "president" in p:
            self.pending.append({"seat": seat, "kind": "privatepar", "co": p["president"]})

    def _lowest(self, i):
        return min(self.auc["bids"][i], key=lambda b: b[1])[0]

    def _resolve(self):
        a = self.auc
        a["war"], i = None, self.cheapest()
        while i is not None and len(a["bids"][i]) == 1:
            s, n = a["bids"][i][0]
            self._take_private(i, s, n)
            i = self.cheapest()
        if i is None:
            if a["last"] is not None:
                self.priority = (a["last"] + 1) % self.n
            self.mode = "sr"
            self._start_sr()
        elif len(a["bids"][i]) > 1:
            a["war"], a["seat"] = i, self._lowest(i)
        else:
            a["seat"] = a["resume"]

    def _auction_buy(self, act, q):
        a, s, i = self.auc, q["seat"], self.cheapest()
        if a["war"] is not None:
            raise Illegal("this private is being fought over: bid or pass")
        if self.spendable(s, i) < a["price"][i]:
            raise Illegal("not enough uncommitted cash")
        a["passes"], a["resume"], a["last"] = 0, (s + 1) % self.n, s
        self._take_private(i, s, a["price"][i])
        self._resolve()

    def _auction_bid(self, act, q):
        a, s, i, n = self.auc, q["seat"], whole(act["private"]), whole(act["bid"])
        if not 0 <= i < len(a["sold"]) or a["sold"][i]:
            raise Illegal("that private isn't for sale")
        if a["war"] is not None and i != a["war"]:
            raise Illegal("only the private being fought over can be bid on")
        if a["war"] is None and i == self.cheapest():
            raise Illegal("the cheapest is bought, not bid on")
        if n < self.min_bid(i):
            raise Illegal(f"the least bid is ${self.min_bid(i)}")
        if n > self.spendable(s, i):
            raise Illegal("not enough uncommitted cash")
        a["bids"][i] = [b for b in a["bids"][i] if b[0] != s] + [(s, n)]
        a["passes"] = 0
        a["seat"] = self._lowest(i) if a["war"] is not None else (s + 1) % self.n

    def _auction_pass(self, act, q):
        a, s = self.auc, q["seat"]
        if a["war"] is not None:
            w = a["war"]
            a["bids"][w] = [b for b in a["bids"][w] if b[0] != s]
            if len(a["bids"][w]) > 1:
                a["seat"] = self._lowest(w)
            else:
                self._resolve()
            return
        a["passes"] += 1
        nxt = (s + 1) % self.n
        if a["passes"] >= self.n:
            a["passes"] = 0
            if not a["sold"][0]:
                a["price"][0] -= 5
                if a["price"][0] <= 0:
                    a["resume"], a["last"] = (nxt + 1) % self.n, nxt
                    self._take_private(0, nxt, 0)
                    self._resolve()
                    return
            else:
                self._pay_privates()
        a["seat"] = nxt

    def _privatepar_par(self, act, q):
        p = whole(act["par"])
        if p not in PAR_VALUES:
            raise Illegal(f"par is one of {PAR_VALUES}")
        self.pending.pop(0)
        self._start_company(q["co"], q["seat"], p)

    def _start_company(self, cid, seat, par):
        c = self.co[cid]
        c.par, c.president = par, seat
        self.shares[cid][seat] += 2
        c.ipo -= 2
        self.place_token(cid, self.rules.par_cell[par])
        self.say(f"Seat {seat} starts {cid} at ${par}.")
        self.event("par", co=cid, seat=seat, par=par)
        self._after_trade(cid)

    # ------------------------------------------------------------ stock rounds
    def _start_sr(self):
        self.sr += 1
        self.srs = {"seat": self.priority, "passes": 0, "acted": False, "last": None, "sold": []}
        self.say(f"Stock round {self.sr}.")

    def _next_sr(self):
        s = self.srs
        if s["acted"]:
            s["passes"] = 0
        else:
            s["passes"] += 1
        s["acted"] = False
        if s["passes"] >= self.n:
            self._end_sr()
        else:
            s["seat"] = (s["seat"] + 1) % self.n

    def must_sell(self, seat):
        """Over the certificate limit, with something that can be sold, in a round that allows it."""
        return (self.opt["must_sell_down"] and self.sr > 1 and self.certs(seat) > self.cert_limit
                and any(self._max_sale(c, seat) for c in self.co))

    def _stock_pass(self, act, q):
        if self.must_sell(q["seat"]):
            raise Illegal("you are over the certificate limit and must sell")
        self._next_sr()

    def _max_sale(self, cid, seat):
        """The most shares this seat can sell at once, in tens of percent."""
        c, n = self.co[cid], self.shares[cid][seat]
        if c.cell is None or n == 0:
            return 0
        if c.president == seat and self.successor(cid, seat, 1) is None:
            n -= 2
        return max(0, min(n, 5 - c.pool))

    def _do_sale(self, cid, seat, n):
        c, price = self.co[cid], self.price(cid)
        old = c.president
        self.shares[cid][seat] -= n
        c.pool += n
        self.from_bank(seat=seat, n=n * price)
        at = c.cell
        for _ in range(n):
            at = (at[0] + 1, at[1]) if (at[0] + 1, at[1]) in self.rules.cells else at
        self.place_token(cid, at)
        self.say(f"Seat {seat} sells {n * 10}% of {cid} at ${price}; it falls to ${self.price(cid)}.")
        self.event("sale", co=cid, seat=seat, n=n, price=price, dumped=False)
        self._after_trade(cid)
        if old == seat and c.president != seat:
            self.stats[-1]["dumped"] = True

    def _stock_sell(self, act, q):
        cid, n, s = act["co"], whole(act["n"]), q["seat"]
        if self.sr == 1:
            raise Illegal("nothing may be sold in the first stock round")
        if not 1 <= n <= self._max_sale(cid, s):
            raise Illegal(f"you can sell at most {self._max_sale(cid, s)}")
        self._do_sale(cid, s, n)
        self.srs["acted"], self.srs["last"] = True, s
        self.srs["sold"].append((s, cid))

    def _may_hold(self, cid, seat, shares, certs):
        c = self.co[cid]
        if not self.opt["strict_limits"]:
            return None
        yellow = c.cell is not None and self.rules.cells[c.cell][1]
        if not yellow and self.shares[cid][seat] + shares > 6:
            return "that would be over 60%"
        if not yellow and self.certs(seat) + certs > self.cert_limit:
            return f"that would be over the certificate limit of {self.cert_limit}"
        return None

    def why_not_buy(self, cid, seat, src):
        c = self.co[cid]
        if self.must_sell(seat):
            return "you are over the certificate limit and must sell"
        if c.par is None:
            return "it hasn't been started"
        if src not in ("ipo", "pool") or getattr(c, src) < 1:
            return f"there is no share in the {src}"
        if not self.opt["rebuy_same_round"] and (seat, cid) in self.srs["sold"]:
            return "you sold it this round"
        cost = c.par if src == "ipo" else self.price(cid)
        if self.cash[seat] < cost:
            return f"it costs ${cost}"
        return self._may_hold(cid, seat, 1, 1)

    def _stock_buy(self, act, q):
        cid, src, s = act["co"], act["from"], q["seat"]
        why = self.why_not_buy(cid, s, src)
        if why:
            raise Illegal(why)
        c = self.co[cid]
        cost = c.par if src == "ipo" else self.price(cid)
        setattr(c, src, getattr(c, src) - 1)
        self.shares[cid][s] += 1
        self.from_bank(seat=s, n=-cost)
        self.say(f"Seat {s} buys {cid} from the {src} for ${cost}.")
        self._after_trade(cid)
        self.srs["acted"], self.srs["last"] = True, s
        self._next_sr()

    def why_not_par(self, cid, seat, par):
        c = self.co[cid]
        if self.must_sell(seat):
            return "you are over the certificate limit and must sell"
        if c.par is not None:
            return "it has been started"
        if par not in PAR_VALUES:
            return f"par is one of {PAR_VALUES}"
        p6 = next((i for i, p in enumerate(self.rules.privates) if p.get("president") == cid), None)
        if p6 is not None and self.private_owner[p6] is None:
            return "its president's certificate comes with a private"
        if self.cash[seat] < 2 * par:
            return f"it costs ${2 * par}"
        return self._may_hold(cid, seat, 2, 1)

    def _stock_par(self, act, q):
        cid, par, s = act["co"], whole(act["par"]), q["seat"]
        why = self.why_not_par(cid, s, par)
        if why:
            raise Illegal(why)
        self.from_bank(seat=s, n=-2 * par)
        self._start_company(cid, s, par)
        self.srs["acted"], self.srs["last"] = True, s
        self._next_sr()

    def _after_trade(self, cid):
        c = self.co[cid]
        if c.president is not None:
            q = self.successor(cid, c.president, self.shares[cid][c.president])
            if q is not None:
                self.say(f"Seat {q} becomes president of {cid}.")
                self.event("president", co=cid, old=c.president, new=q)
                c.president = q
        if not c.floated and c.par is not None and c.ipo <= 4:
            c.floated = True
            self.from_bank(cid=cid, n=10 * c.par)
            self.say(f"{cid} floats with ${10 * c.par}.")
            self.event("float", co=cid, par=c.par)

    def _end_sr(self):
        up = [c for c in self.co.values() if c.cell is not None and c.ipo == 0 and c.pool == 0]
        for c in sorted(up, key=lambda c: (-self.price(c.id), -c.cell[1], c.rank)):
            to = (c.cell[0] - 1, c.cell[1])
            if c.cell[1] >= 0 and to in self.rules.cells and self.rules.may_enter(to, self.levels(c.id)):
                self.place_token(c.id, to)
        if self.srs["last"] is not None:
            self.priority = (self.srs["last"] + 1) % self.n
        self.mode, self.or_in_set = "or", 0
        self.set_ors = self.rules.harvesters[self.phase]["ors"]
        self._start_or()

    # ------------------------------------------------------------ operating rounds
    def _pay_privates(self):
        for i, o in self.private_owner.items():
            if isinstance(o, int):
                self.from_bank(seat=o, n=self.rules.privates[i]["pays"])
            elif o in self.co:
                self.from_bank(cid=o, n=self.rules.privates[i]["pays"])

    def _start_or(self):
        self.or_in_set += 1
        self.ors_played += 1
        self.say(f"{self.or_name()}, {self.or_in_set} of {self.set_ors} in its set ({self.color()}).")
        self._pay_privates()
        for c in self.co.values():
            c.operated = False
        self._next_company()

    def _next_company(self):
        c = next((c for c in self.order() if not c.operated), None)
        if c is None:
            self._end_or()
            return
        self.turn = {"co": c.id, "step": "trade", "built": False, "harvested": 0, "got": [0] * 5, "sold": 0, "offers": 0, "free": 0,
                     "done_harvest": False}

    def _end_or(self):
        self.turn = None
        e = self.rules.exports[self.color()]
        before, sent = list(self.rung), [0] * 5
        for g in range(5):
            p = self.sell_price(g)
            sent[g] = min(self.stock[g], e["budget"] // p) if p <= e["ceiling"] else 0
            self.stock[g] -= sent[g]
            self.rung[g] = max(0, min(len(self.rules.receive) - 1,
                                      self.rung[g] + self.rules.price_steps(self.stock[g])))
        self.event("or_end", exports=sent, prices=[self.rules.receive[r] for r in before], stock=list(self.stock),
                   color=self.color(), companies=sum(c.floated for c in self.co.values()), left=list(self.left))
        if self.ors_played >= self.opt["max_ors"]:
            self.over = self.stopped = True
        elif self.or_in_set < self.set_ors:
            self._start_or()
        elif self.broke or self.colonized == "last":
            self.over = True
        else:
            if self.colonized == "set":
                self.colonized = "last"
            self.mode = "sr"
            self._start_sr()

    def _step(self, *steps):
        if self.turn["step"] not in steps:
            raise Illegal({"trade": "harvest, sell or pay first", "sell": "the harvest is in: sell and then pay or withhold",
                           "buy": "the dividend is done: buy harvesters or end the turn"}[self.turn["step"]])

    def _trading(self):
        self._step("trade")
        if self.turn["built"] and not self.opt["trade_after_build"]:
            raise Illegal("trading comes before building")

    def _operate_buy(self, act, q):
        self._trading()
        c, g, n = self.co[q["co"]], good(act["good"]), whole(act.get("n", 1))
        if n < 1:
            raise Illegal("buy at least 1")
        cost = 0
        for k in range(n):
            here = k < self.stock[g]
            cost += self.rules.pay[self.rung[g]] if here else self.rules.imports
        if cost > c.cash:
            raise Illegal(f"that costs ${cost} and {c.id} has ${c.cash}")
        taken = min(n, self.stock[g])
        extra, after = [0] * 5, list(self.stock)
        extra[g], after[g] = n, self.stock[g] - taken
        if self.must_build_home(c.id) and c.cash - cost < self.village_cost(c.id, extra, after):
            raise Illegal(f"{c.id} couldn't pay for its home after that")
        self.stock[g] -= taken
        c.goods[g] += n
        self.from_bank(cid=c.id, n=-cost)
        if n > taken:
            self.event("import", co=c.id, good=g, n=n - taken)
        self.event("bought", co=c.id, good=g, n=taken, cost=cost)

    def _operate_sell(self, act, q):
        c, g, n = self.co[q["co"]], good(act["good"]), whole(act.get("n", 1))
        t = self.turn
        if t["step"] == "sell":  # the new harvest, for the pot that is paid or withheld
            if not 1 <= n <= min(t["got"][g], c.goods[g]):
                raise Illegal(f"only {t['got'][g]} {GOODS[g]} of this harvest can be sold")
            t["got"][g] -= n
            t["sold"] += n * self.sell_price(g)
            c.goods[g] -= n
            self.stock[g] += n
            return
        self._trading()
        if not 1 <= n <= c.goods[g]:
            raise Illegal(f"{c.id} has {c.goods[g]} {GOODS[g]}")
        extra = [0] * 5
        extra[g] = -n
        if self.strands(c.id, n * self.sell_price(g), extra, True):
            raise Illegal(f"{c.id} couldn't pay for its home after that")
        c.goods[g] -= n
        self.stock[g] += n
        self.from_bank(cid=c.id, n=n * self.sell_price(g))
        self.event("treasury_sale", co=c.id, good=g, n=n, price=self.sell_price(g))

    # ---- deals
    def _offer(self, act, q, other, body):
        """Ask the other president, or just do it if one player is president of both."""
        if self.turn["offers"] >= MAX_OFFERS:
            raise Illegal("no more offers this turn")
        self.turn["offers"] += 1
        seat = other if isinstance(other, int) else self.co[other].president
        item = {"seat": seat, "kind": "consent", "co": q["co"], "by": q["seat"], "say": str(act.get("say", ""))[:400], **body}
        if seat == q["seat"]:
            self._carry_out(item)
        else:
            self.pending.insert(0, item)

    def _partner(self, cid, mine):
        o = self.co.get(cid)
        if o is None or cid == mine or not o.floated or o.cell is None:
            raise Illegal("there is no such company to deal with")
        if not self.has_home(cid):
            raise Illegal(f"{cid} has no marker on the board, so nobody can deal with it")
        return o

    def _operate_deal(self, act, q):
        c, o = self.co[q["co"]], self._partner(act["with"], q["co"])
        give, take, pay = basket(act.get("give", {})), basket(act.get("take", {})), whole(act.get("pay", 0))
        if self.turn["step"] == "sell":
            if any(take) or not any(give) or pay > -1:
                raise Illegal("the harvest is only sold, for at least $1: give goods, and a negative pay")
            if any(n > min(self.turn["got"][g], c.goods[g]) for g, n in enumerate(give)):
                raise Illegal("only goods of this harvest can be sold now")
        else:
            self._trading()
            if any(n > c.goods[g] for g, n in enumerate(give)):
                raise Illegal(f"{c.id} doesn't have those goods")
            if not any(give) and not any(take):
                raise Illegal("no goods change hands")
            if any(give) and not any(take) and pay > -1:
                raise Illegal(f"{o.id} must pay at least $1")
            if any(take) and not any(give) and pay < 1:
                raise Illegal(f"{c.id} must pay at least $1")
        if any(n > o.goods[g] for g, n in enumerate(take)):
            raise Illegal(f"{o.id} doesn't have those goods")
        if pay > c.cash or -pay > o.cash:
            raise Illegal("there isn't that much money")
        if self.turn["step"] == "trade" and self.strands(c.id, -pay, [t - g for t, g in zip(take, give)]):
            raise Illegal(f"{c.id} couldn't pay for its home after that")
        self._offer(act, q, o.id, {"deal": "goods", "with": o.id, "give": give, "take": take, "pay": pay})

    def _operate_private(self, act, q):
        c, i, n = self.co[q["co"]], whole(act["private"]), whole(act["price"])
        owner = self.private_owner.get(i)
        if not isinstance(owner, int):
            raise Illegal("no player owns that")
        p = self.rules.privates[i]
        if "president" in p:
            raise Illegal("a company may not buy that one")
        if not 2 <= self.phase_number() < 5:
            raise Illegal("companies buy privates from phase 2 until phase 5")
        if not p["face"] / 2 <= n <= 2 * p["face"]:
            raise Illegal("the price is half to twice face")
        if n > c.cash:
            raise Illegal(f"{c.id} has ${c.cash}")
        if self.strands(c.id, -n):
            raise Illegal(f"{c.id} couldn't pay for its home after that")
        self._offer(act, q, owner, {"deal": "private", "private": i, "price": n})

    def _operate_buy_harvester(self, act, q):
        """From another company."""
        self._step("buy")
        c, o, ph, n = self.co[q["co"]], self._partner(act["with"], q["co"]), whole(act["phase"]), whole(act["price"])
        if not any(self.rules.harvesters[h[0]]["phase"] == ph for h in o.harvesters):
            raise Illegal(f"{o.id} has no {ph}")
        if not 1 <= n <= c.cash:
            raise Illegal("pay at least $1, from the treasury")
        if len(c.harvesters) >= self.limit():
            raise Illegal(f"{c.id} is at its limit")
        self._offer(act, q, o.id, {"deal": "harvester", "with": o.id, "phase": ph, "price": n})

    def _consent_accept(self, act, q):
        self.pending.pop(0)
        self._carry_out(q)

    def _consent_refuse(self, act, q):
        self.pending.pop(0)
        self.say(f"Seat {q['seat']} refuses." + (f" \"{str(act['say'])[:400]}\"" if act.get("say") else ""))
        self.event("refused", **{k: v for k, v in q.items() if k != "kind"})

    def _carry_out(self, q):
        c = self.co[q["co"]]
        if q["deal"] == "private":
            self.from_bank(seat=self.private_owner[q["private"]], n=q["price"])
            self.from_bank(cid=c.id, n=-q["price"])
            self.private_owner[q["private"]] = c.id
            c.privates.append(q["private"])
            self.event("private_sold", co=c.id, private=q["private"], price=q["price"], seat=q["seat"])
        else:
            o = self.co[q["with"]]
            own = o.president == c.president
            if q["deal"] == "harvester":
                h = next(h for h in o.harvesters if self.rules.harvesters[h[0]]["phase"] == q["phase"])
                o.harvesters.remove(h)
                c.harvesters.append(h)
                c.cash -= q["price"]
                o.cash += q["price"]
                self._first_harvester(c.id)
                self.event("harvester_deal", co=c.id, other=o.id, number=q["phase"], price=q["price"], own=own)
            else:
                for g in range(5):
                    c.goods[g] += q["take"][g] - q["give"][g]
                    o.goods[g] += q["give"][g] - q["take"][g]
                if self.turn["step"] == "sell":  # into the pot: the bank holds it until it is paid or withheld
                    self.from_bank(cid=o.id, n=q["pay"])
                    self.turn["sold"] -= q["pay"]
                    self.turn["got"] = [a - b for a, b in zip(self.turn["got"], q["give"])]
                else:
                    o.cash += q["pay"]
                    c.cash -= q["pay"]
                self.event("deal", co=c.id, other=o.id, give=q["give"], take=q["take"], pay=q["pay"], own=own, step=self.turn["step"])
        self.say(f"Deal: {c.id}, " + ", ".join(f"{k} {v}" for k, v in q.items() if k in ("deal", "with", "give", "take", "pay", "price", "phase", "private")))

    # ---- building
    def _build_ok(self):
        self._step("trade")
        if self.turn["built"]:
            raise Illegal("it has built this turn")

    def _pay_goods(self, cid, kind):
        c, r = self.co[cid], self.rules.recipes[kind]
        short = [(GOODS[g], q - c.goods[g]) for g, q in enumerate(r) if c.goods[g] < q]
        if short:
            raise Illegal("it needs " + ", ".join(f"{n} more {g}" for g, n in short))
        return r

    def _spend(self, cid, r):
        for g, q in enumerate(r):
            self.co[cid].goods[g] -= q

    def _built(self, cid, kind, at):
        self.turn["built"] = True
        self.say(f"{cid} builds: {kind} at {at}.")
        self.event("build", co=cid, what=kind, at=at)
        if self.colonized is None and self.pieces_left(1) == 0 and self.pieces_left(2) == 0:
            self.colonized = "set"
            self.say("The island is fully colonized: this set is finished, then one more stock round and one last set.")
            self.event("colonized", co=cid)

    def free_marker(self, cid):
        return len(self.board.markers(cid)) < self.rules.markers

    def village_sites(self, cid):
        if not self.has_home(cid):
            return self.home_sites(cid)
        if not self.free_marker(cid):
            return []
        # roads lead to it; a corner of the network that is a settlement isn't free anyway
        return sorted(c for c in self.board.reach(cid) if self.board.free_corner(c))

    def road_pairs(self, cid):
        """Every two roads that can be laid together, in an order that works. Each pair once."""
        b, first, out, seen = self.board, self.board.road_spots(cid), [], set()
        for x in first:
            c = b.clone()
            c.roads.add(x)
            for y in c.road_spots(cid):
                if frozenset((x, y)) not in seen:
                    seen.add(frozenset((x, y)))
                    out.append((x, y))
        return out

    def slot_sites(self, cid):
        if not self.free_marker(cid):
            return []
        home = self.has_home(cid)
        if not home and self.phase_number() < 2:
            return []
        near = self.board.reach(cid) if home else self.board.sites
        return sorted(c for c in self.board.sites if c in near and self.board.open_slot(c) and cid not in self.board.sites[c][1])

    def upgrade_sites(self, cid, level=None):
        top = {"yellow": 0, "green": 1, "brown": 2}[self.color()]
        near = self.board.reach(cid) if self.has_home(cid) else self.board.sites
        return sorted(c for c, s in self.board.sites.items() if c in near and s[0] < top and (level is None or s[0] == level) and self.pieces_left(s[0] + 1) != 0)

    def pieces_left(self, level):
        """Towns (1) or cities (2) still in the supply, or None if there is no limit."""
        n = self.rules.pieces[level]
        return None if n is None else n - sum(s[0] == level for s in self.board.sites.values())

    def _operate_road(self, act, q):
        self._build_ok()
        b, spots = self._laid(q["co"], act, self.opt["roads_per_build"])
        self._spend(q["co"], self._pay_goods(q["co"], "road"))
        self.board = b
        self._built(q["co"], "road", "+".join(spots))

    def _laid(self, cid, act, most):
        """The board with these roads on it, one after the other, so the second may extend the first."""
        if not self.has_home(cid):
            raise Illegal("its home comes first")
        spots = [act["at"]] if isinstance(act["at"], str) else list(act["at"])
        if not 1 <= len(spots) <= most:
            raise Illegal("one road" if most == 1 else f"one to {most} roads")
        b = self.board.clone()
        for e in spots:
            if e not in b.road_spots(cid):
                raise Illegal(f"{e} isn't a free edge connected to {cid}")
            b.roads.add(e)
        return b, spots

    def _operate_village(self, act, q):
        self._build_ok()
        at, cid = act["at"], q["co"]
        if at not in self.village_sites(cid):
            raise Illegal(f"{cid} can't build a village at {at}")
        home = not self.has_home(cid)
        self._spend(cid, self._pay_goods(cid, "village"))
        self.board.sites[at] = [0, [cid]]
        self._built(cid, "home" if home else "village", at)

    def _place_free_marker(self, act, cid, at, home):
        """After an upgrade. A home must take it."""
        site = self.board.sites[at]
        if cid not in site[1] and self.free_marker(cid) and (home or act.get("marker", True)):
            site[1].append(cid)

    def _operate_upgrade(self, act, q):
        self._build_ok()
        at, cid = act["at"], q["co"]
        if at not in self.upgrade_sites(cid):
            lv = self.board.sites[at][0] if at in self.board.sites else None
            if lv in (0, 1) and self.pieces_left(lv + 1) == 0:
                raise Illegal(f"there is no {LEVELS[lv + 1]} left in the supply")
            raise Illegal(f"{cid} can't upgrade {at} now")
        home, kind = not self.has_home(cid), LEVELS[self.board.sites[at][0] + 1]
        self._spend(cid, self._pay_goods(cid, kind))
        self.board.sites[at][0] += 1
        self._place_free_marker(act, cid, at, home)
        self._built(cid, kind, at)

    def _operate_slot(self, act, q):
        self._build_ok()
        at, cid = act["at"], q["co"]
        if at not in self.slot_sites(cid):
            raise Illegal(f"{cid} can't place a marker at {at}")
        fee = self.rules.fees[self.board.sites[at][0]]
        if self.co[cid].cash < fee:
            raise Illegal(f"the slot costs ${fee}")
        self.from_bank(cid=cid, n=-fee)
        self.board.sites[at][1].append(cid)
        self._built(cid, "slot", at)

    def _effect(self, cid, name):
        i = next((i for i in self.co[cid].privates if self.rules.privates[i]["name"] == name), None)
        if i is None:
            raise Illegal(f"{cid} doesn't own {name}")
        return i

    def _close(self, i):
        o = self.private_owner[i]
        if o in self.co:
            self.co[o].privates.remove(i)
        self.private_owner[i] = "closed"

    def _operate_free_roads(self, act, q):
        """Beside the turn's build, before or after it: this isn't one."""
        self._step("trade")
        cid, i = q["co"], self._effect(q["co"], "Roads")
        b, spots = self._laid(cid, act, 2)
        self.board = b
        self._close(i)
        self.say(f"{cid} builds: free roads at {'+'.join(spots)}.")
        self.event("build", co=cid, what="free roads", at="+".join(spots))

    def _operate_free_town(self, act, q):
        self._build_ok()
        cid, i, at = q["co"], self._effect(q["co"], "Builder"), act["at"]
        if at not in self.upgrade_sites(cid, 0):
            raise Illegal(f"{cid} can't upgrade {at} now")
        home = not self.has_home(cid)
        self.board.sites[at][0] = 1
        self._place_free_marker(act, cid, at, home)
        self._close(i)
        self._built(cid, "free town", at)

    def _operate_import2(self, act, q):
        cid, i, take = q["co"], self._effect(q["co"], "Importer"), basket(act["take"])
        if sum(take) != 2:
            raise Illegal("take exactly 2 goods")
        for g in range(5):
            self.co[cid].goods[g] += take[g]
        self._close(i)
        self.say(f"{cid} takes 2 goods with the Importer.")

    # ---- harvest and dividend
    def _operate_harvest(self, act, q):
        """{"visits": [[harvester, corner, [hexes], [bonus goods]], ...]} or {"prefer": {good: weight}} for the best by those."""
        self._step("trade")
        cid = q["co"]
        if self.must_build_home(cid):
            raise Illegal(f"{cid} must build its home first")
        hs, must = self.harv_xy(cid), self.opt["visit_must_harvest"]
        if "visits" in act:
            visits = [[h, c, x, [good(g) for g in b]] for h, c, x, b in act["visits"]]
        else:
            w = [self.sell_price(g) for g in range(5)]
            for k, v in (act.get("prefer") or {}).items():
                w[good(k)] = max(0.01, float(v))
            visits = self.board.best_harvest(cid, hs, w, must)
        why, got = self.board.check_harvest(cid, hs, visits, must)
        if why:
            raise Illegal(why)
        if not sum(got):
            raise Illegal("there is nothing it can harvest: pay nothing instead")
        c = self.co[cid]
        c.goods = [a + b for a, b in zip(c.goods, got)]
        self.turn.update(step="sell", got=got, harvested=sum(got))
        self.say(f"{cid} harvests " + ", ".join(f"{n} {GOODS[g]}" for g, n in enumerate(got) if n) + ".")
        self.event("harvest", co=cid, got=list(got))

    def _dividend(self, cid, withhold):
        c, t = self.co[cid], self.turn
        sold = t["sold"]
        paid = 0 if withhold else self.rules.paid_out(sold)
        per = paid // 10
        for s in range(self.n):
            self.from_bank(seat=s, n=self.shares[cid][s] * per)
        self.from_bank(cid=cid, n=c.pool * per + sold - paid)
        old = self.price(cid)
        to = self.moved(cid, self.rules.steps(paid, old))
        c.last_paid, c.operated = per, True
        self.place_token(cid, to)
        self.say(f"{cid} {'withholds' if withhold else 'pays'} ${sold if withhold else paid}; ${old} to ${self.price(cid)}.")
        self.event("dividend", co=cid, sold=sold, paid=paid, withheld=withhold, price=old, after=self.price(cid), treasury=c.cash)
        t["step"], t["got"], t["sold"] = "buy", [0] * 5, 0
        if to[1] < 0:
            self._fail(cid, "share price")
            self._next_company()

    def _pre_dividend(self, cid):
        self._step("trade", "sell")
        if self.must_build_home(cid):
            raise Illegal(f"{cid} must build its home first")

    def _operate_pay(self, act, q):
        self._pre_dividend(q["co"])
        self._dividend(q["co"], False)

    def _operate_withhold(self, act, q):
        self._pre_dividend(q["co"])
        if self.turn["sold"] == 0:
            raise Illegal("nothing was sold: pay nothing")
        self._dividend(q["co"], True)

    # ---- harvesters
    def _first_harvester(self, cid):
        for i, p in enumerate(self.rules.privates):
            if p.get("president") == cid and self.private_owner[i] != "closed":
                self._close(i)

    def why_not_harvester(self, cid):
        c, i = self.co[cid], self.on_sale()
        n, limit = len(c.harvesters), self.limit()
        if not self.opt["limit_before"] and i > self.phase:
            h = self.rules.harvesters[i]
            n = sum(self.rules.harvesters[x[0]]["phase"] != h["rusts"] for x in c.harvesters)
            limit = h["limit"]
        if n >= limit:
            return f"{cid} is at its limit of {limit}"
        if c.cash < self.rules.harvesters[i]["price"] and c.harvesters:
            return f"it costs ${self.rules.harvesters[i]['price']}"
        return None

    def _operate_harvester(self, act, q):
        self._step("buy")
        cid, i = q["co"], self.on_sale()
        c, h, face = self.co[cid], self.rules.harvesters[i], str(act.get("face", ""))
        why = self.why_not_harvester(cid)
        if why:
            raise Illegal(why)
        if not face and len(h["faces"]) == 1:
            face = h["faces"][0]
        if face not in h["faces"]:
            raise Illegal(f"choose a face: {' or '.join(h['faces'])}")
        if c.cash >= h["price"]:
            self._buy_harvester(cid, i, h["faces"].index(face))
            return
        # forced: goods, then the president, then the president's other shares, and if that isn't enough it fails
        n = 0
        for g in range(5):
            n += c.goods[g] * self.sell_price(g)
            self.stock[g] += c.goods[g]
            c.goods[g] = 0
        self.from_bank(cid=cid, n=n)
        self._forced(cid, i, h["faces"].index(face))

    def forced_sales(self, cid, seat):
        return [(k, self._max_sale(k, seat)) for k in self.co if k != cid and self._max_sale(k, seat) > 0]

    def _forced(self, cid, i, face):
        c, price = self.co[cid], self.rules.harvesters[i]["price"]
        seat = c.president
        if c.cash >= price:
            self._buy_harvester(cid, i, face)
        elif c.cash + self.cash[seat] >= price:
            need = price - c.cash
            self.cash[seat] -= need
            c.cash += need
            self.say(f"Seat {seat} pays ${need} towards {cid}'s harvester.")
            self.event("forced", co=cid, seat=seat, paid=need)
            self._buy_harvester(cid, i, face)
        elif self.forced_sales(cid, seat):
            self.pending.insert(0, {"seat": seat, "kind": "forced", "co": cid, "harvester": i, "face": face})
        else:
            self._fail(cid, "no harvester")
            self._next_company()

    def _forced_sell(self, act, q):
        cid, n = act["co"], whole(act["n"])
        if cid == q["co"] or not 1 <= n <= self._max_sale(cid, q["seat"]):
            raise Illegal("those shares can't be sold")
        self.pending.pop(0)
        self._do_sale(cid, q["seat"], n)
        self.event("forced_sale", co=q["co"], sold=cid, n=n, seat=q["seat"])
        self._forced(q["co"], q["harvester"], q["face"])

    def _buy_harvester(self, cid, i, face):
        c, h = self.co[cid], self.rules.harvesters[i]
        self.from_bank(cid=cid, n=-h["price"])
        if not h.get("unlimited"):
            self.left[i] -= 1
        c.harvesters.append([i, face])
        self.say(f"{cid} buys a {h['faces'][face]} for ${h['price']}.")
        self.event("harvester", co=cid, number=h["phase"], face=h["faces"][face])
        self._first_harvester(cid)
        if i > self.phase:
            self._start_phase(i)

    def _start_phase(self, i):
        self.phase, h = i, self.rules.harvesters[i]
        self.say(f"Phase {h['phase']} begins.")
        lost = {}
        for c in self.co.values():
            keep = [x for x in c.harvesters if self.rules.harvesters[x[0]]["phase"] != h["rusts"]]
            if len(keep) < len(c.harvesters):
                lost[c.id] = len(c.harvesters) - len(keep)
            c.harvesters = keep
        self.event("phase", number=h["phase"], rusted=lost)
        if h.get("closesPrivates"):
            for k, o in list(self.private_owner.items()):
                if o != "closed":
                    self._close(k)
        self._ask_discards()

    def _ask_discards(self):
        for c in self.co.values():
            if len(c.harvesters) > self.limit():
                if len({tuple(h) for h in c.harvesters}) == 1:
                    while len(c.harvesters) > self.limit():
                        self._discard(c, 0)
                else:
                    self.pending.append({"seat": c.president, "kind": "discard", "co": c.id})

    def _discard(self, c, k):
        h = c.harvesters.pop(k)
        if self.opt["discards_to_bank"] and not self.rules.harvesters[h[0]].get("unlimited"):
            self.left[h[0]] += 1
        self.event("discard", co=c.id, number=self.rules.harvesters[h[0]]["phase"])

    def _discard_discard(self, act, q):
        c, k = self.co[q["co"]], whole(act["n"])
        if not 0 <= k < len(c.harvesters):
            raise Illegal("there is no such harvester")
        self._discard(c, k)
        if len(c.harvesters) <= self.limit():
            self.pending.pop(0)

    # ---- the end of a turn
    def _operate_give(self, act, q):
        self._step("buy")
        c, g, n = self.co[q["co"]], good(act["good"]), whole(act.get("n", 1))
        if not 1 <= n <= min(c.goods[g], sum(c.goods) - self.storage()):
            raise Illegal("only what is over the storage limit is given up")
        c.goods[g] -= n
        self.stock[g] += n
        self.event("gave_up", co=c.id, good=g, n=n)

    def _operate_end(self, act, q):
        self._step("buy")
        c = self.co[q["co"]]
        if not c.harvesters:
            raise Illegal("it must buy a harvester")
        if sum(c.goods) > self.storage():
            raise Illegal(f"it holds {sum(c.goods)} goods and may keep {self.storage()}: give up the rest")
        self._next_company()

    def _fail(self, cid, why):
        c = self.co[cid]
        self.say(f"{cid} is bankrupt ({why}).")
        self.event("failed", co=cid, why=why, president=c.president, cash=c.cash, harvesters=len(c.harvesters))
        self.from_bank(cid=cid, n=-c.cash)
        for s in self.board.sites.values():
            if cid in s[1]:
                s[1].remove(cid)
        if self.opt["failed_to_bank"]:
            for h in c.harvesters:
                if not self.rules.harvesters[h[0]].get("unlimited"):
                    self.left[h[0]] += 1
        for i in list(c.privates):
            self._close(i)
        self.shares[cid] = [0] * self.n
        self.pending = [p for p in self.pending if p.get("co") != cid]
        c.reset()

    # ------------------------------------------------------------ what can be answered
    def legal(self):
        """Answers to the question. Open ranges (bids, deals, private prices) are represented by samples."""
        q = self.question()
        if q is None:
            return []
        return getattr(self, f"_legal_{q['kind']}")(q)

    def _legal_auction(self, q):
        a, s, out = self.auc, q["seat"], [{"do": "pass"}]
        i = self.cheapest()
        if a["war"] is None and self.spendable(s, i) >= a["price"][i]:
            out.append({"do": "buy"})
        for k in ([a["war"]] if a["war"] is not None else range(i + 1, len(a["sold"]))):
            if not a["sold"][k] and self.min_bid(k) <= self.spendable(s, k):
                out.append({"do": "bid", "private": k, "bid": self.min_bid(k)})
        return out

    def _legal_privatepar(self, q):
        return [{"do": "par", "par": p} for p in PAR_VALUES]

    def _legal_stock(self, q):
        s, out = q["seat"], [] if self.must_sell(q["seat"]) else [{"do": "pass"}]
        for cid in self.co:
            for src in ("ipo", "pool"):
                if self.why_not_buy(cid, s, src) is None:
                    out.append({"do": "buy", "co": cid, "from": src})
            out += [{"do": "par", "co": cid, "par": p} for p in PAR_VALUES if self.why_not_par(cid, s, p) is None]
            if self.sr > 1:
                out += [{"do": "sell", "co": cid, "n": n} for n in range(1, self._max_sale(cid, s) + 1)]
        return out

    def _legal_consent(self, q):
        return [{"do": "refuse"}, {"do": "accept"}]

    def _legal_discard(self, q):
        return [{"do": "discard", "n": k} for k in range(len(self.co[q["co"]].harvesters))]

    def _legal_forced(self, q):
        return [{"do": "sell", "co": k, "n": n} for k, m in self.forced_sales(q["co"], q["seat"]) for n in range(1, m + 1)]

    def _legal_operate(self, q):
        """Every kind of thing that can be done, with each built thing at each place; trades one good at a time."""
        c, t, out = self.co[q["co"]], self.turn, []
        home = self.must_build_home(c.id)
        if t["step"] == "trade":
            if self.opt["trade_after_build"] or not t["built"]:
                for g in range(5):
                    out.append({"do": "buy", "good": GOODS[g], "n": 1})
                    if c.goods[g]:
                        out.append({"do": "sell", "good": GOODS[g], "n": 1})
                for i, o in self.private_owner.items():
                    if isinstance(o, int) and "president" not in self.rules.privates[i] and 2 <= self.phase_number() < 5:
                        f = self.rules.privates[i]["face"]
                        out += [{"do": "private", "private": i, "price": p} for p in (f, 2 * f)]
            if not t["built"]:
                r = self.rules.recipes
                enough = {k: all(a >= b for a, b in zip(c.goods, v)) for k, v in r.items()}
                if enough["village"]:
                    out += [{"do": "village", "at": x} for x in self.village_sites(c.id)]
                if enough["road"] and self.has_home(c.id):
                    out += [{"do": "road", "at": x} for x in self.board.road_spots(c.id)]
                    if self.opt["roads_per_build"] > 1:
                        out += [{"do": "road", "at": [x, y]} for x, y in self.road_pairs(c.id)]
                out += [{"do": "upgrade", "at": x} for x in self.upgrade_sites(c.id) if enough[LEVELS[self.board.sites[x][0] + 1]]]
                out += [{"do": "slot", "at": x} for x in self.slot_sites(c.id) if c.cash >= self.rules.fees[self.board.sites[x][0]]]
                names = {self.rules.privates[i]["name"] for i in c.privates}
                if "Builder" in names:
                    out += [{"do": "free_town", "at": x} for x in self.upgrade_sites(c.id, 0)]
            if any(self.rules.privates[i]["name"] == "Roads" for i in c.privates) and self.has_home(c.id):
                out += [{"do": "free_roads", "at": [x]} for x in self.board.road_spots(c.id)]
                out += [{"do": "free_roads", "at": [x, y]} for x, y in self.road_pairs(c.id)]
            if any(self.rules.privates[i]["name"] == "Importer" for i in c.privates):
                out += [{"do": "import2", "take": {GOODS[g]: 2}} for g in range(5)]
            if not home:
                if c.harvesters and self.has_home(c.id):
                    out.append({"do": "harvest"})
                out.append({"do": "pay"})
        elif t["step"] == "sell":
            out += [{"do": "sell", "good": GOODS[g], "n": 1} for g in range(5) if min(t["got"][g], c.goods[g]) > 0]
            out.append({"do": "pay"})
            if t["sold"]:
                out.append({"do": "withhold"})
        else:
            if self.why_not_harvester(c.id) is None:
                out += [{"do": "harvester", "face": f} for f in self.rules.harvesters[self.on_sale()]["faces"]]
            if len(c.harvesters) < self.limit() and t["offers"] < MAX_OFFERS:
                for o in self.co.values():
                    if o is not c and o.floated and self.has_home(o.id) and o.harvesters and c.cash:
                        out.append({"do": "buy_harvester", "with": o.id, "phase": self.rules.harvesters[o.harvesters[0][0]]["phase"],
                                    "price": min(c.cash, 100)})
            if sum(c.goods) > self.storage():
                out += [{"do": "give", "good": GOODS[g], "n": 1} for g in range(5) if c.goods[g]]
            elif c.harvesters:
                out.append({"do": "end"})
        # the ones with a money condition, or tied to the home, are tried rather than worked out twice
        return [a for a in out if a["do"] not in ("buy", "sell", "private", "buy_harvester") or self.allowed(a)]

    def allowed(self, action):
        g = self.clone()
        try:
            g.apply(action)
            return True
        except Illegal:
            return False

    # ------------------------------------------------------------ must always be true
    def check(self):
        money = self.bank + sum(self.cash) + sum(c.cash for c in self.co.values())
        assert money == self.rules.bank, ("money", money)
        assert all(x >= 0 for x in self.cash), ("player cash", self.cash)
        for c in self.co.values():
            assert c.cash >= 0, ("treasury", c.id, c.cash)
            assert all(x >= 0 for x in c.goods), ("goods", c.id, c.goods)
            assert c.ipo + c.pool + sum(self.shares[c.id]) == 10, ("shares", c.id)
            assert 0 <= c.pool <= 5 and c.ipo >= 0, ("pool", c.id, c.pool)
            assert len(self.board.markers(c.id)) <= self.rules.markers, ("markers", c.id)
            if c.president is not None:
                assert self.shares[c.id][c.president] >= 2, ("president", c.id)
                assert max(self.shares[c.id]) == self.shares[c.id][c.president], ("most shares", c.id)
            if not any(p["kind"] == "discard" for p in self.pending):
                assert len(c.harvesters) <= self.limit(), ("limit", c.id)
        assert all(x >= 0 for x in self.stock), ("stock", self.stock)
        for lv in (1, 2):
            assert self.pieces_left(lv) is None or self.pieces_left(lv) >= 0, ("pieces", LEVELS[lv])
        for at, (lv, ms) in self.board.sites.items():
            assert len(ms) <= lv + 1 and len(set(ms)) == len(ms), ("slots", at)
            assert all(d not in self.board.sites for d in self.board.geo.adj[at]), ("spacing", at)


def whole(x):
    if isinstance(x, bool) or not isinstance(x, int):
        raise Illegal(f"{x!r} isn't a whole number")
    return x


def good(x):
    if isinstance(x, int) and not isinstance(x, bool) and 0 <= x < 5:
        return x
    if x not in GOODS:
        raise Illegal(f"{x!r} isn't a good")
    return GOODS.index(x)


def basket(d):
    out = [0] * 5
    for k, v in d.items():
        v = whole(v)
        if v < 0:
            raise Illegal("goods can't be negative")
        out[good(k)] += v
    return out


def replay(players, seed, actions, options=None, changes=None, rules=None):
    g = Game(players, seed, options, changes, rules)
    for a in actions:
        g.apply(a)
    return g
