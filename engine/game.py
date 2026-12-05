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
    "visit_must_harvest": True,  # kept for old matches: a harvester always works at least one hex where it visits
    "limit_before": True,        # the harvester limit is checked before a purchase rusts anything
    "discards_to_bank": False,   # discarded harvesters go back on sale
    "failed_to_bank": False,     # a failed company's harvesters go back on sale
    "trade_after_build": False,  # True: trading stays open until the harvest
    "robber": False,             # the robber variant: bribes in stock rounds, a hex that produces nothing
    "robber_gives": True,        # the good the bandit takes goes to a company of the winner's choice (False: it leaves the game, as before opus21)
    "rebuy_same_round": False,   # True: a player may buy back a company they sold this stock round
    "must_sell_down": True,      # a player over the certificate limit, or over 60% of a company out of yellow, must sell before passing or buying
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
            h["n"] = int(h["faces"][0])   # the goods it works: its number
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
        self.recipes = {k: [v.get(x, 0) for x in GOODS] for k, v in ch.get("recipes", gd["recipes"]).items()}
        self.fees = [gd["slotFee"][x] for x in LEVELS]
        # how many there are of each level; a town that becomes a city goes back to the supply. None: no limit
        self.pieces = ch.get("pieces", [None, gd["pieces"]["town"], gd["pieces"]["city"]])
        self.cubes = ch.get("cubes", gd.get("cubes"))   # goods of each kind in the box; None: no limit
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
        self.seating = list(range(players))   # the seats going to the left around the table; the auction may change it
        self.pending = []  # questions that interrupt: discard, consent, forced, robber
        self.bribes = []   # this stock round's bribes for the robber: [seat, total, when it reached that], the money set aside
        self.turn = None   # the operating company's turn
        self.queue_done = False
        self.log, self.actions, self.stats = [], [], []
        self.mode = "auction"
        # 1880's: one private at a time, in order, the first bid going round the table
        self.auc = {"lot": 0, "price": [p["face"] for p in self.rules.privates], "sold": [False] * len(self.rules.privates),
                    "bids": [[] for _ in self.rules.privates], "out": [], "first": self.priority, "seat": self.priority}

    def clone(self):
        g = copy.copy(self)
        g.board = self.board.clone()
        for k in ("cash", "stock", "rung", "left", "seating"):
            setattr(g, k, list(getattr(self, k)))
        g.co = {}
        for k, c in self.co.items():
            d = copy.copy(c)
            d.goods, d.harvesters, d.privates = list(c.goods), [list(h) for h in c.harvesters], list(c.privates)
            g.co[k] = d
        g.shares = {k: list(v) for k, v in self.shares.items()}
        g.private_owner = dict(self.private_owner)
        g.pending, g.turn, g.auc = copy.deepcopy(self.pending), copy.deepcopy(self.turn), copy.deepcopy(self.auc)
        g.bribes = [list(b) for b in self.bribes]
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
        n = sum(1 for i, o in self.private_owner.items() if o == seat and isinstance(o, int))   # until closed, in every phase
        for cid, c in self.co.items():
            if c.cell is None or not self.rules.cells[c.cell][1]:
                n += self.shares[cid][seat] - (c.president == seat)
        return n

    def bribe_of(self, seat):
        return next((b[1] for b in self.bribes if b[0] == seat), 0)

    def worth(self, seat):
        return self.cash[seat] + self.bribe_of(seat) + sum(self.shares[c][seat] * self.price(c) for c in self.co if self.co[c].cell is not None)

    def harv_n(self, cid):
        return [self.rules.harvesters[i]["n"] for i, f in self.co[cid].harvesters]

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

    def supply(self, g):
        """Goods of this kind still in the supply: the cubes are a limit. None if there is no limit."""
        if self.rules.cubes is None:
            return None
        return self.rules.cubes - self.stock[g] - sum(c.goods[g] for c in self.co.values())

    def _from_supply(self, got):
        """Goods coming out of the supply (a harvest, an import, Importer): refused if the cubes have run out."""
        for g, n in enumerate(got):
            left = self.supply(g)
            if n and left is not None and n > left:
                raise Illegal(f"only {left} {GOODS[g]} left in the supply")

    def home_possible(self, cid):
        """A home can still be placed: a coastal village, or from green an open slot or an upgrade."""
        return bool(self.home_sites(cid) or self.slot_sites(cid) or self.upgrade_sites(cid))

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
            s = self.next_seat(seat, k)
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
            return {"seat": self.srs["seat"], "kind": "stock", **({"bought": True} if self.srs.get("bought") else {})}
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

    # ------------------------------------------------------------ the auction (1880's)
    def min_bid(self, i):
        b = self.auc["bids"][i]
        return b[-1][1] + 5 if b else self.auc["price"][i]

    def next_seat(self, seat, k=1):
        """The seat k places to the left of this one, in the current seating."""
        return self.seating[(self.seating.index(seat) + k) % self.n]

    def opener(self, i):
        return self.next_seat(self.auc["first"], i)

    def _reseat(self):
        """After the auction, players change seats into order of cash, least first; equal cash keeps the order they
        sat in, counting to the left from the first bidder on the first private. The least cash takes priority."""
        start = self.seating.index(self.auc["first"])
        old = self.seating[start:] + self.seating[:start]
        self.seating = sorted(old, key=lambda s: (self.cash[s], old.index(s)))
        self.priority = self.seating[0]
        self.say("Players change seats by cash, least first: " + ", ".join(f"seat {s} (${self.cash[s]})" for s in self.seating) + f". Seat {self.priority} has priority.")
        self.event("reseat", seating=list(self.seating))

    def _take_private(self, i, seat, n):
        self.auc["sold"][i] = True
        self.from_bank(seat=seat, n=-n)
        self.private_owner[i] = seat
        self.say(f"Seat {seat} gets {self.rules.privates[i]['name']} for ${n}.")
        self.event("private", private=i, seat=seat, price=n)
        self.auc["out"], self.auc["bids"][i] = [], []
        self.auc["lot"] = i + 1
        if i + 1 < len(self.rules.privates):
            self.auc["seat"] = self.opener(i + 1)
        else:
            self._reseat()
            self.mode = "sr"
            self._start_sr()

    def _next_bidder(self, s):
        a = self.auc
        while True:
            s = self.next_seat(s)
            if s not in a["out"]:
                return s

    def _auction_bid(self, act, q):
        a, s, i, n = self.auc, q["seat"], self.auc["lot"], whole(act["bid"])
        if whole(act.get("private", i)) != i:
            raise Illegal(f"only {self.rules.privates[i]['name']} is being auctioned now")
        if n < self.min_bid(i):
            raise Illegal(f"the least bid is ${self.min_bid(i)}")
        if n > self.cash[s]:
            raise Illegal(f"you have ${self.cash[s]}")
        a["bids"][i].append((s, n))
        if len(a["out"]) == self.n - 1:
            self._take_private(i, s, n)
        else:
            a["seat"] = self._next_bidder(s)

    def _auction_pass(self, act, q):
        a, s, i = self.auc, q["seat"], self.auc["lot"]
        a["out"].append(s)
        if a["bids"][i]:
            if len(a["out"]) == self.n - 1:
                self._take_private(i, *a["bids"][i][-1])
                return
        elif len(a["out"]) == self.n:  # nobody wants it: cheaper, and asked again in the same order
            a["out"], a["seat"] = [], self.opener(i)
            a["price"][i] -= 5
            if a["price"][i] <= 0:
                self._take_private(i, self.opener(i), 0)
            return
        a["seat"] = self._next_bidder(s)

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
        self.srs = {"seat": self.priority, "passes": 0, "acted": False, "last": None, "sold": [], "bought": False}
        self.say(f"Stock round {self.sr}.")

    def _next_sr(self):
        s = self.srs
        if s["acted"]:
            s["passes"] = 0
        else:
            s["passes"] += 1
        s["acted"], s["bought"] = False, False
        if s["passes"] >= self.n:
            self._end_sr()
        else:
            s["seat"] = self.next_seat(s["seat"])

    def over_sixty(self, seat):
        """Companies out of the yellow zone of which this seat holds more than 60% (bought while they were yellow)."""
        return [cid for cid, c in self.co.items() if c.cell is not None and not self.rules.cells[c.cell][1] and self.shares[cid][seat] > 6]

    def sell_down_why(self, seat):
        over = self.over_sixty(seat)
        if over and not (self.certs(seat) > self.cert_limit):
            return f"you hold more than 60% of {', '.join(over)}, which has left the yellow zone, and must sell down"
        return "you are over the certificate limit and must sell"

    def must_sell(self, seat):
        """Over the certificate limit, or over 60% of a company out of yellow, with something that can be sold,
        in a round that allows it."""
        if not (self.opt["must_sell_down"] and self.sr > 1):
            return False
        over_limit = self.certs(seat) > self.cert_limit and any(self._max_sale(c, seat) for c in self.co)
        return over_limit or any(self._max_sale(c, seat) for c in self.over_sixty(seat))

    def may_bribe(self, seat):
        return self.opt["robber"] and self.sr >= 2 and self.cash[seat] > 0

    def _after_buying(self, seat):
        """A buy or a start ends the turn, unless a bribe may still follow it (the bribe comes last)."""
        if self.may_bribe(seat):
            self.srs["bought"] = True
        else:
            self._next_sr()

    def _not_after_buying(self):
        if self.srs.get("bought"):
            raise Illegal("after buying, the turn ends; only a bribe may follow")

    def _stock_pass(self, act, q):
        if self.srs.get("bought"):   # ending the turn after a buy: the player acted, so this is not a pass
            self._next_sr()
            return
        if self.must_sell(q["seat"]):
            raise Illegal(self.sell_down_why(q["seat"]))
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
        self._not_after_buying()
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
            return self.sell_down_why(seat)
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
        self._not_after_buying()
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
        self._after_buying(s)

    def why_not_par(self, cid, seat, par):
        c = self.co[cid]
        if self.must_sell(seat):
            return self.sell_down_why(seat)
        if c.par is not None:
            return "it has been started"
        if par not in PAR_VALUES:
            return f"par is one of {PAR_VALUES}"
        if self.cash[seat] < 2 * par:
            return f"it costs ${2 * par}"
        return self._may_hold(cid, seat, 2, 1)

    def _stock_par(self, act, q):
        self._not_after_buying()
        cid, par, s = act["co"], whole(act["par"]), q["seat"]
        why = self.why_not_par(cid, s, par)
        if why:
            raise Illegal(why)
        self.from_bank(seat=s, n=-2 * par)
        self._start_company(cid, s, par)
        self.srs["acted"], self.srs["last"] = True, s
        self._after_buying(s)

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

    def _stock_bribe(self, act, q):
        """The robber: set your bribe to a higher total; the money waits until the round ends."""
        if not self.opt["robber"]:
            raise Illegal("the robber isn't used in this game")
        if self.sr < 2:
            raise Illegal("there is no bribing in the first stock round")
        s, total = q["seat"], whole(act["total"])
        mine = self.bribe_of(s)
        if total <= mine:
            raise Illegal(f"a bribe must be raised above your ${mine}" if mine else "a bribe is at least $1")
        if total - mine > self.cash[s]:
            raise Illegal(f"you have ${self.cash[s]}")
        self.cash[s] -= total - mine
        self.bribes = [b for b in self.bribes if b[0] != s] + [[s, total, len(self.actions)]]
        self.srs["last"] = s   # a bribe is an action: priority goes to the player after the last to buy, sell or bribe
        self.srs["acted"] = True   # and it is not a pass
        self.say(f"Seat {s} bribes the robber: ${total} in all.")
        self.event("bribe", seat=s, total=total)
        self._next_sr()   # the bribe is the last action of the turn

    def _settle_bribes(self):
        if not self.bribes:
            return
        win = max(self.bribes, key=lambda b: (b[1], -b[2]))
        for s, n, _ in self.bribes:
            if s != win[0]:
                self.cash[s] += n
        self.bank += win[1]
        self.bribes = []
        self.say(f"Seat {win[0]} wins the robber for ${win[1]}.")
        self.event("robber_won", seat=win[0], price=win[1])
        self.pending.append({"seat": win[0], "kind": "robber"})

    def robbed(self, h):
        """The companies a robber on hex h could take a good from: a marker in a settlement touching it, and goods held."""
        if h is None:
            return []
        return [cid for cid, c in self.co.items() if sum(c.goods) and any(h in self.rules.geo.touch[m] for m in self.board.markers(cid))]

    def _robber_move(self, act, q):
        h = act.get("hex")
        if h is None and self.board.robber is not None:
            raise Illegal("once on the island, the bandit stays on it: move it to a hex or leave it where it is")
        if h is not None:
            h = whole(h)
            if not 0 <= h < len(self.board.tiles):
                raise Illegal("there is no such hex")
        victims, cid = self.robbed(h), act.get("co")
        if victims:
            if cid not in victims:
                raise Illegal("name one of " + ", ".join(victims) + ", which have markers there and hold goods, and a good it holds")
            g = good(act.get("good"))
            if not self.co[cid].goods[g]:
                raise Illegal(f"{cid} holds no {GOODS[g]}")
            to = act.get("to")
            if self.opt["robber_gives"]:
                if to not in self.bandit_takers(cid):
                    raise Illegal("give the good to one of " + ", ".join(self.bandit_takers(cid)) + " (to)")
            elif to is not None:
                raise Illegal("the good is removed, not given (no to)")
        elif cid is not None:
            raise Illegal("no company there holds goods: nothing is taken")
        self.pending.pop(0)
        self.board.robber = h
        took, to = "", act.get("to") if victims else None
        if victims:
            self.co[cid].goods[g] -= 1
            took = f" and takes 1 {GOODS[g]} from {cid}" + (f", giving it to {to}" if to else "")
            if to:
                self.co[to].goods[g] += 1
        self.say(f"Seat {q['seat']} puts the robber " + (f"on hex {h} ({GOODS[self.board.tiles[h]]})" if h is not None else "off the island") + took + ".")
        self.event("robber", seat=q["seat"], hex=h, co=cid if victims else None, good=GOODS[g] if victims else None, to=to)

    def bandit_takers(self, victim):
        """Companies that may be given the good the bandit takes: any started company but the one robbed."""
        return [c for c, x in self.co.items() if x.floated and c != victim]

    def _end_sr(self):
        self._settle_bribes()
        up = [c for c in self.co.values() if c.cell is not None and c.ipo == 0 and c.pool == 0]
        for c in sorted(up, key=lambda c: (-self.price(c.id), -c.cell[1], c.rank)):
            to = (c.cell[0] - 1, c.cell[1])
            if c.cell[1] >= 0 and to in self.rules.cells and self.rules.may_enter(to, self.levels(c.id)):
                self.place_token(c.id, to)
        if self.srs["last"] is not None:
            self.priority = self.next_seat(self.srs["last"])
        self.mode, self.or_in_set = "or", 0
        self.set_ors = self.rules.harvesters[self.phase]["ors"]
        self._start_or()

    # ------------------------------------------------------------ operating rounds
    def _pay_privates(self):
        if self.phase_number() < 5:
            for i, o in self.private_owner.items():
                if isinstance(o, int):
                    self.from_bank(seat=o, n=self.rules.privates[i]["pays"])

    def _start_or(self):
        self.or_in_set += 1
        self.ors_played += 1
        self.say(f"{self.or_name()}, {self.or_in_set} of {self.set_ors} in its set ({self.color()}).")
        self._pay_privates()
        for c in self.co.values():
            c.operated = False
        self._next_company()

    def _next_company(self):
        while True:
            c = next((c for c in self.order() if not c.operated), None)
            if c is None:
                self._end_or()
                return
            if self.has_home(c.id) or self.home_possible(c.id):
                break
            self._fail(c.id, "it has nowhere to place its home")   # closing leaves the order, so the next is chosen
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
        self._from_supply([n - taken if x == g else 0 for x in range(5)])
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
        if q["deal"] == "use":
            self._do_use(q["co"], q["private"], q["act"])
            return
        else:
            o = self.co[q["with"]]
            own = o.president == c.president
            if q["deal"] == "harvester":
                h = next(h for h in o.harvesters if self.rules.harvesters[h[0]]["phase"] == q["phase"])
                o.harvesters.remove(h)
                c.harvesters.append(h)
                c.cash -= q["price"]
                o.cash += q["price"]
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
        if not home and self.color() == "yellow":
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
        there = list(self.board.sites[at][1])
        for o in there:  # split among the companies already there; with nobody there it stays with the bank
            self.from_bank(cid=o, n=fee // len(there))
        self.board.sites[at][1].append(cid)
        self._built(cid, "slot", at)
        self.event("slot_fee", co=cid, at=at, fee=fee, to=there)

    def _close(self, i):
        self.private_owner[i] = "closed"

    def why_not_use(self, i):
        o = self.private_owner.get(i)
        if not isinstance(o, int) or isinstance(o, bool):
            return "no player owns that"
        p = self.rules.privates[i]
        if not p["from"] <= self.phase_number() <= p["until"]:
            return f"{p['name']} can't be used in this phase"

    def _operate_use(self, act, q):
        """A private's ability, used by its owner in the turn of a company they are president of. Windfall and Importer
        may give their goods to another company instead, if its president agrees."""
        cid, i, seat = q["co"], whole(act["private"]), q["seat"]
        why = self.why_not_use(i)
        if why:
            raise Illegal(why)
        owner, to = self.private_owner[i], act.get("to", cid)
        if owner != seat:
            raise Illegal("a private is used only by its owner, in the turn of a company they are president of")
        if to != cid:
            if self.rules.privates[i]["effect"] not in ("windfall", "importer"):
                raise Illegal(f"{self.rules.privates[i]['name']} is for the company whose turn it is")
            self._partner(to, cid)
        self.clone()._do_use(cid, i, act)  # all of it must be possible before anyone is asked
        self._offer(act, q, to, {"deal": "use", "private": i, "owner": owner, "to": to, "act": {k: v for k, v in act.items() if k != "say"}})

    def _do_use(self, cid, i, act):
        p, c, to = self.rules.privates[i], self.co[cid], self.co[act.get("to", cid)]
        what, owner = p["effect"], self.private_owner[i]
        if what == "windfall":
            g = good(act["good"])
            if self.stock[g] < 1:
                raise Illegal(f"there is no {GOODS[g]} in stock")
            self.stock[g] -= 1
            to.goods[g] += 1
            said = f"1 {GOODS[g]} from the market for {to.id}"
        elif what == "importer":
            take = basket(act["take"])
            if sum(take) != 2:
                raise Illegal("take exactly 2 goods")
            self._from_supply(take)
            to.goods = [a + b for a, b in zip(to.goods, take)]
            said = f"{bag_of(take)} for {to.id}"
        elif what == "demand":
            take = basket(act["take"])
            if not 1 <= sum(take) <= 10:
                raise Illegal("remove 1 to 10 goods")
            if any(a > b for a, b in zip(take, self.stock)):
                raise Illegal("there isn't that much in stock")
            self.stock = [a - b for a, b in zip(self.stock, take)]
            said = f"{bag_of(take)} removed from the market"
        elif what == "highway":
            self._step("trade")
            self.board, spots = self._laid(cid, act, 2)
            said = f"free roads at {'+'.join(spots)}"
            self.event("build", co=cid, what="free roads", at="+".join(spots))
        elif what == "settlers":
            self._build_ok()
            at, home = act["at"], not self.has_home(cid)
            if at not in self.village_sites(cid):
                raise Illegal(f"{cid} can't build a village at {at}")
            self.board.sites[at] = [0, [cid]]
            said = f"a free village at {at}"
            self._built(cid, "free home" if home else "free village", at)
        else:
            self._build_ok()
            at, level, home = act["at"], {"migration": 0, "explosion": 1}[what], not self.has_home(cid)
            if at not in self.upgrade_sites(cid, level):
                raise Illegal(f"{cid} can't upgrade {at} now")
            self.board.sites[at][0] += 1
            self._place_free_marker(act, cid, at, home)
            said = f"a free {LEVELS[level + 1]} at {at}"
            self._built(cid, f"free {LEVELS[level + 1]}", at)
        self._close(i)
        self.say(f"Seat {owner} closes {p['name']}, in {cid}'s turn: {said}.")
        self.event("used", co=cid, private=i, seat=owner, to=to.id)

    # ---- harvest and dividend
    def _operate_harvest(self, act, q):
        """{"visits": [[harvester, corner, [hexes], [bonus goods]], ...]} or {"prefer": {good: weight}} for the best by those."""
        self._step("trade")
        cid = q["co"]
        if self.must_build_home(cid):
            raise Illegal(f"{cid} must build its home first")
        hs, must = self.harv_n(cid), self.opt["visit_must_harvest"]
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
        if "visits" not in act:   # the best harvest: no more of a good than the supply holds (the cubes are a limit)
            short = [max(0, n - self.supply(g)) if self.supply(g) is not None else 0 for g, n in enumerate(got)]
            if any(short):
                got = [n - s for n, s in zip(got, short)]
                self.say(f"{cid} cannot produce " + ", ".join(f"{s} {GOODS[g]}" for g, s in enumerate(short) if s) + ": the cubes have run out.")
        if not sum(got):
            raise Illegal("there is nothing it can harvest: pay nothing instead")
        self._from_supply(got)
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

    def forced_sales(self, cid, seat, i=None):
        """What the president may sell toward a forced purchase: per company, at most the shares that cover the
        shortfall (shares sold together go at the price before the sale)."""
        out = []
        for k in self.co:
            m = self._max_sale(k, seat) if k != cid else 0
            if m <= 0:
                continue
            if i is not None:
                short = self.rules.harvesters[i]["price"] - self.co[cid].cash - self.cash[seat]
                m = min(m, max(1, -(-short // self.price(k))))
            out.append((k, m))
        return out

    def _forced(self, cid, i, face):
        c, price = self.co[cid], self.rules.harvesters[i]["price"]
        seat = c.president
        if c.cash >= price:
            self._buy_harvester(cid, i, face)
        elif c.cash + self.cash[seat] >= price:
            need = price - c.cash
            self.cash[seat] -= need
            c.cash += need
            self.say(f"Seat {seat} pays ${need} toward {cid}'s harvester.")
            self.event("forced", co=cid, seat=seat, paid=need)
            self._buy_harvester(cid, i, face)
        elif self.forced_sales(cid, seat):
            self.pending.insert(0, {"seat": seat, "kind": "forced", "co": cid, "harvester": i, "face": face})
        else:
            self._fail(cid, "no harvester")
            self._next_company()

    def _forced_sell(self, act, q):
        cid, n = act["co"], whole(act["n"])
        most = dict(self.forced_sales(q["co"], q["seat"], q["harvester"])).get(cid, 0)
        if not 1 <= n <= most:
            raise Illegal(f"at most {most} of {cid}: only enough to cover the purchase" if most else "those shares can't be sold")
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
            for k, o in list(self.private_owner.items()):  # they stop paying; the ones that can still be used stay
                if o != "closed" and self.rules.privates[k]["until"] < h["phase"]:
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
        self.say(f"{cid} closes ({why}).")
        self.event("failed", co=cid, why=why, president=c.president, cash=c.cash, harvesters=len(c.harvesters))
        self.from_bank(cid=cid, n=-c.cash)
        for s in self.board.sites.values():
            if cid in s[1]:
                s[1].remove(cid)
        if self.opt["failed_to_bank"]:
            for h in c.harvesters:
                if not self.rules.harvesters[h[0]].get("unlimited"):
                    self.left[h[0]] += 1
        self.shares[cid] = [0] * self.n
        self.pending = [p for p in self.pending if p.get("co") != cid]
        c.reset()

    # ------------------------------------------------------------ what can be answered
    def legal(self):
        """Answers to the question. Open ranges (bids, deals) are represented by samples."""
        q = self.question()
        if q is None:
            return []
        return getattr(self, f"_legal_{q['kind']}")(q)

    def _legal_auction(self, q):
        i = self.auc["lot"]
        n = self.min_bid(i)
        return [{"do": "pass"}] + ([{"do": "bid", "bid": n}] if n <= self.cash[q["seat"]] else [])

    def _legal_robber(self, q):
        out = [] if self.board.robber is not None else [{"do": "move", "hex": None}]
        for h in range(len(self.board.tiles)):
            victims = self.robbed(h)
            if not victims:
                out.append({"do": "move", "hex": h})
            for cid in victims:
                takes = [{"do": "move", "hex": h, "co": cid, "good": GOODS[x]} for x in range(5) if self.co[cid].goods[x]]
                if self.opt["robber_gives"]:
                    takes = [dict(t, to=to) for t in takes for to in self.bandit_takers(cid)]
                out += takes
        return out

    def _legal_stock(self, q):
        if self.srs.get("bought"):   # after a buy: a bribe, or end the turn
            s = q["seat"]
            return [{"do": "pass"}] + ([{"do": "bribe", "total": self.bribe_of(s) + min(self.cash[s], 10)}] if self.may_bribe(s) else [])
        s, out = q["seat"], [] if self.must_sell(q["seat"]) else [{"do": "pass"}]
        if self.opt["robber"] and self.sr >= 2 and self.cash[s] > 0:
            out.append({"do": "bribe", "total": self.bribe_of(s) + min(self.cash[s], 10)})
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
        return [{"do": "sell", "co": k, "n": n} for k, m in self.forced_sales(q["co"], q["seat"], q["harvester"]) for n in range(1, m + 1)]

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
            out += self._legal_use(c.id)
            if not home:
                if c.harvesters and self.has_home(c.id) and self.board.best_harvest(c.id, self.harv_n(c.id), [1] * 5, self.opt["visit_must_harvest"]):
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
        return [a for a in out if a["do"] not in ("buy", "sell", "buy_harvester") or self.allowed(a)]

    def _legal_use(self, cid):
        t, out = self.turn, []
        if t["offers"] >= MAX_OFFERS:
            return out
        for i, p in enumerate(self.rules.privates):
            if self.why_not_use(i) or self.private_owner.get(i) != self.co[cid].president:
                continue
            u, e = {"do": "use", "private": i}, p["effect"]
            if e == "windfall":
                out += [{**u, "good": GOODS[g]} for g in range(5) if self.stock[g]]
            elif e == "importer":
                out += [{**u, "take": {GOODS[g]: 2}} for g in range(5)]
            elif e == "demand":
                out += [{**u, "take": {GOODS[g]: min(10, n)}} for g, n in enumerate(self.stock) if n]
            elif e == "highway":
                if self.has_home(cid):
                    out += [{**u, "at": [x]} for x in self.board.road_spots(cid)] + [{**u, "at": [x, y]} for x, y in self.road_pairs(cid)]
            elif not t["built"]:
                out += [{**u, "at": x} for x in (self.village_sites(cid) if e == "settlers" else self.upgrade_sites(cid, {"migration": 0, "explosion": 1}[e]))]
        return out

    def allowed(self, action):
        g = self.clone()
        try:
            g.apply(action)
            return True
        except Illegal:
            return False

    # ------------------------------------------------------------ must always be true
    def check(self):
        money = self.bank + sum(self.cash) + sum(c.cash for c in self.co.values()) + sum(b[1] for b in self.bribes)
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
        assert all(self.supply(g) is None or self.supply(g) >= 0 for g in range(5)), ("cubes", [self.supply(g) for g in range(5)])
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


def bag_of(b):
    return ", ".join(f"{n} {GOODS[g]}" for g, n in enumerate(b) if n)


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
