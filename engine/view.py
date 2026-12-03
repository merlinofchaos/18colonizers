"""The game as text, for a player who sees nothing else. Everything on the table is open, so every seat gets the same."""
import re
from pathlib import Path

from game import PAR_VALUES
from board import GOODS, LEVELS, edge, ends, growth, home_value, scarcity, site_value

DRAFT = Path(__file__).resolve().parent.parent / "rules-draft.md"


def rules_text():
    """The rules draft without its notes to the designer."""
    t = DRAFT.read_text()
    t = t[t.index("## 1. Object"):]
    t = re.sub(r" ?\*\*\[(CHECK|OPEN)\]\*\* ?", " ", t)
    return re.sub(r"[ \t]+\n", "\n", t).replace("  ", " ").replace(" .", ".").replace(" ,", ",").replace(" ;", ";")


def bag(v):
    return ", ".join(f"{n} {GOODS[g]}" for g, n in enumerate(v) if n) or "none"


def at(g, c):
    """A corner, and what it touches."""
    return f"{c} ({'+'.join(GOODS[x] for x in g.board.goods_at(c))})"


def faces(g, hs):
    return ", ".join(g.rules.harvesters[i]["faces"][f] for i, f in hs) or "none"


def table(g, seat):
    """Everything public, marked with which seat is reading."""
    L, R = [], g.rules
    where = {"auction": "The auction of the privates", "sr": f"Stock round {g.sr}",
             "or": f"Operating round: {g.or_name()}, {g.or_in_set} of {g.set_ors} in its set"}[g.mode]
    L.append(f"{where}. Phase {g.phase_number()}, {g.color()}. Harvester limit {g.limit()}, storage {g.storage()}. "
             f"Bank ${g.bank}{' (BROKEN: this set is the last)' if g.broke else ''}. {ending(g)}Priority: seat {g.priority}.")
    L.append("(OR X (Y.Z) is the Xth operating round of the game, the Zth since stock round Y. Write them that way.)")
    if g.opt["robber"]:
        L.append(robber(g))
    L.append("\nPLAYERS (certificate limit " + str(g.cert_limit) + ")")
    for s in range(g.n):
        own = "; ".join(f"{c} {n * 10}%{' president' if g.co[c].president == s else ''}" for c in g.co for n in [g.shares[c][s]] if n)
        pv = ", ".join(R.privates[i]["name"] for i, o in g.private_owner.items() if o == s and isinstance(o, int))
        L.append(f"  seat {s}{' (YOU)' if s == seat else ''}: ${g.cash[s]}, {g.certs(s)} certificates, worth ${g.worth(s)}. Shares: {own or 'none'}."
                 + (f" Privates: {pv}." if pv else ""))
    live = [c for c in g.co.values() if c.par is not None]
    L.append("\nCOMPANIES" + ("" if live else ": none started"))
    for c in live:
        r, k = c.cell
        yellow = ", yellow zone" if R.cells[c.cell][1] else ""
        L.append(f"  {c.id}: par {c.par}, price {g.price(c.id)} (row {r + 1}, column {k + 1}{yellow}), president seat {c.president}, "
                 f"IPO {c.ipo * 10}%, pool {c.pool * 10}%{'' if c.floated else ', NOT FLOATED'}.")
        if c.floated:
            ms = g.board.markers(c.id)
            homes = "; ".join(f"{LEVELS[g.board.sites[m][0]]} {at(g, m)}" for m in ms) or "NO MARKER ON THE BOARD"
            L.append(f"      treasury ${c.cash}. Goods: {bag(c.goods)}. Harvesters: {faces(g, c.harvesters)}. {len(ms)} of {R.markers} markers: {homes}."
                     + (f" Privates: {', '.join(R.privates[i]['name'] for i in c.privates)}." if c.privates else "")
                     + f" {cap(g, c.id)} {paid_lately(g, c.id)}")
    rest = [c.id for c in g.co.values() if c.par is None]
    if rest:
        L.append("  Not started: " + ", ".join(f"{x} ({R.names[x]})" for x in rest) + ".")
    if g.order():
        L.append("  Operating order at today's prices: " + ", ".join(c.id for c in g.order()) + ".")
    e = R.exports[g.color()]
    L.append("\nMARKET (companies receive / pay; import $%d when there is no stock)" % R.imports)
    for i in range(5):
        L.append(f"  {GOODS[i]}: {g.stock[i]} in stock, receive {g.sell_price(i)} / pay {R.pay[g.rung[i]]}")
    L.append(f"  At the end of the OR each good exports floor({e['budget']} / receive price) if that price is {e['ceiling']} or less; "
             f"then, by what is left: none up two steps, under {R.rise} up one, over {R.fall} down one, {R.fall2} or more down two.")
    i = g.on_sale()
    L.append("\nHARVESTERS for sale, in order: " + "; ".join(
        f"{'/'.join(h['faces'])} ${h['price']} x{'unlimited' if h.get('unlimited') else n}" + (f" (rusts {h['rusts']}s)" if h["rusts"] else "")
        for h, n in zip(R.harvesters[i:], g.left[i:]) if n or h.get("unlimited")))
    b = g.board
    left = [f"{g.pieces_left(k)} {name}" for k, name in ((1, "towns"), (2, "cities")) if g.pieces_left(k) is not None]
    if left:
        L.append("\nLEFT TO BUILD, for everyone: " + ", ".join(left) + ". A town that becomes a city goes back. The end of the game is set off when both are 0.")
    if b.sites or b.roads:
        L.append("\nON THE ISLAND")
        for c in sorted(b.sites):
            lv, ms = b.sites[c]
            free = lv + 1 - len(ms)
            L.append(f"  {LEVELS[lv]} at {at(g, c)}: {', '.join(ms) or 'no markers'}" + (f", {free} open slot{'s' if free > 1 else ''}" if free else ", full"))
        L.append("  roads: " + (", ".join(sorted(b.roads)) or "none"))
    return "\n".join(L)


def ending(g):
    """How near the end is."""
    if g.colonized == "last":
        return "FULLY COLONIZED: " + ("after this stock round comes the LAST set. " if g.mode == "sr" else "this is the LAST set. ")
    if g.colonized == "set":
        return "FULLY COLONIZED: after this set there is one more stock round and one last set. "
    if g.pieces_left(1) is None or g.pieces_left(2) is None:
        return ""
    return f"The end comes when every town and city is on the island: {g.pieces_left(1)} towns and {g.pieces_left(2)} cities to go. "


def paid_lately(g, cid, n=5):
    """Its dividends a share, the latest last. A company that failed and was started again starts afresh."""
    out = []
    for s in g.stats:
        if s.get("co") == cid and s["kind"] == "failed":
            out = []
        elif s.get("co") == cid and s["kind"] == "dividend":
            out.append(f"${s['paid'] // 10}" + (" (withheld)" if s["withheld"] else ""))
    return "Hasn't operated yet." if not out else f"Paid a share, in its last {len(out[-n:])} turns: " + ", ".join(out[-n:]) + "."


def island(g):
    """The whole map, once: every corner with its hexes and neighbors."""
    L = ["The island. Corners, the hexes they touch (number=good), and the corners next to them. An edge is written c01-c04, lower first."]
    for c in g.rules.geo.corners:
        hx = " ".join(f"{h}={GOODS[g.board.tiles[h]]}" for h in g.rules.geo.touch[c])
        L.append(f"  {c}{' coast' if c in g.rules.geo.coast else ''}: {hx} | {' '.join(g.rules.geo.adj[c])}")
    return "\n".join(L)


def prices(g):
    return [g.sell_price(x) for x in range(5)]


def best_sites(g, cs):
    return sorted(cs, key=lambda c: -site_value(g.board, c, prices(g)))


def site(g, c):
    goods = g.board.goods_at(c)
    return f"{at(g, c)}: {len(goods)} hex{'es' if len(goods) > 1 else ''}, ${sum(g.sell_price(x) for x in goods)} of goods a turn"


def gain(g, cid, c, roads=()):
    """What a marker at c would add for this company: its own harvest before and after, and its price cap."""
    b = g.board.clone()
    b.roads |= set(roads)
    level = b.sites[c][0] if c in b.sites else 0
    if c in b.sites:
        b.sites[c] = [level, b.sites[c][1] + [cid]]
    else:
        b.sites[c] = [0, [cid]]
    out, hs, p = [], g.harv_xy(cid), prices(g)
    if hs:
        def crop(board):
            got = board.check_harvest(cid, hs, board.best_harvest(cid, hs, p), g.opt["visit_must_harvest"])[1]
            return sum(got), sum(n * p[x] for x, n in enumerate(got))
        (n0, v0), (n1, v1) = crop(g.board), crop(b)
        out.append(f"{cid}'s harvest {n0} to {n1} goods (${v0} to ${v1} a turn)")
    before, after = g.rules.ceiling(g.levels(cid)), g.rules.ceiling(g.levels(cid) + [level])
    if before != after:
        out.append(f"its cap {'$' + str(before['from']) if before else 'none'} to {'$' + str(after['from']) if after else 'none'}")
    return ", ".join(out)


def open_homes(g):
    """Open slots in towns and cities that a new company could take as its home."""
    if g.color() == "yellow":
        return ""
    b, L = g.board, []
    for c, (lv, ms) in sorted(b.sites.items(), key=lambda v: -v[1][0]):
        if lv >= 1 and b.open_slot(c):
            L.append(f"{LEVELS[lv]} {at(g, c)}, ${g.rules.fees[lv]} to {' and '.join(ms) or 'the bank'}")
    if not L:
        return ""
    return ("A company started now could take its home in an open slot (one bonus good from a town, two from a city, for each harvester that visits; "
            "it also counts toward the price caps): " + "; ".join(L) + ". But companies operate from the highest share price down, and at the same price the one "
            "there first goes first: any company that operates before a new one, including one started this round at a higher par or earlier at the same par, "
            "may take a slot first.")


def homes(g, cid):
    """Home sites, best first, with what matters about each: how much, how valuable, how rare, and where next."""
    b = g.board
    tiles = ", ".join(f"{GOODS[x]} {b.tiles.count(x)}" for x in sorted(range(5), key=lambda x: b.tiles.count(x)))
    L = [f"{cid} has no home. Where it goes decides what the company can earn for a long time:",
         "  - A settlement gives one good from EACH hex it touches per OR, so a 2-hex home can earn twice what a 1-hex home can. "
         "Working both hexes takes two 1s, or one 1+1.",
         f"  - Valuable and rare goods are better. Hexes on the island, rarest first: {tiles}.",
         "  - Different goods can be built with. brick+lumber is a road every turn.",
         "  - Its next villages are two roads away. Corners with 3 hexes, and more than one of them, are room to grow; others will take them."]
    cs = sorted(g.village_sites(cid), key=lambda c: -home_value(b, c, prices(g)))
    two = [c for c in cs if len(g.rules.geo.touch[c]) > 1]
    if two:
        L.append("  Home sites, the most promising first (a rough ranking, not a rule):")
    for c in two:
        near = best_sites(g, growth(b, c))
        L.append(f"    {site(g, c)}. Two roads away: {'; '.join(at(g, x) for x in near[:4]) or 'nothing'}{f' and {len(near) - 4} more' if len(near) > 4 else ''}")
    one = [c for c in cs if c not in two]
    if one:
        L.append("  With only one hex, half the goods: " + ", ".join(at(g, c) for c in one))
    return "\n".join(L)


def network(g, cid):
    """Where a company can build now, whether or not it has the goods."""
    b, L = g.board, []
    if not g.has_home(cid):
        L.append(homes(g, cid))
    else:
        L.append("Village sites: " + ("; ".join(site(g, c) + (f" ({x})" if (x := gain(g, cid, c)) else "") for c in best_sites(g, g.village_sites(cid))[:6]) or "none"))
        for e in b.road_spots(cid):
            x, y = ends(e)
            far = y if x in b.reach(cid) else x
            what = ("a site for a village" if b.free_corner(far) else LEVELS[b.sites[far][0]] if far in b.sites
                    else "next to a settlement" if any(d in b.sites for d in g.rules.geo.adj[far]) else "open")
            L.append(f"  road {e} reaches {at(g, far)}: {what}")
    if g.has_home(cid) and g.opt["roads_per_build"] > 1:
        L.append(f"One road build lays up to {g.opt['roads_per_build']} of them, for one brick and one lumber together.")
        L.append(two_roads(g, cid))
    if g.slot_sites(cid):
        L.append("Open slots it may take (it can place a marker nowhere else): " + ", ".join(f"{c} ${g.rules.fees[b.sites[c][0]]}" + (f" to {' and '.join(b.sites[c][1])}" if b.sites[c][1] else " to the bank")
                                                                                       + (f" ({x})" if (x := gain(g, cid, c)) else "") for c in g.slot_sites(cid)))
    else:
        L.append("No open slot is connected to it.")
    if g.upgrade_sites(cid):
        L.append("It may upgrade: " + ", ".join(f"{c} to a {LEVELS[b.sites[c][0] + 1]}" for c in g.upgrade_sites(cid)))
    return "\n".join(L)


def two_roads(g, cid):
    """The places worth building at that two roads would reach and one wouldn't."""
    b, best = g.board, {}
    one = {far for e in b.road_spots(cid) for far in ends(e)}
    for x, y in g.road_pairs(cid):
        for c in ends(y):
            if c in b.reach(cid) or c in one:
                continue
            if b.free_corner(c) or c in b.sites and b.open_slot(c) and cid not in b.sites[c][1]:
                best.setdefault(c, (x, y))
    if not best:
        return ""
    return "Two roads together reach: " + "; ".join(
        f"{x}+{y} to {site(g, c)}" + ("" if b.free_corner(c) else f" (open slot in a {LEVELS[b.sites[c][0]]}, ${g.rules.fees[b.sites[c][0]]})")
        + (f" ({z})" if (z := gain(g, cid, c, (x, y))) else "") for c, (x, y) in
        sorted(best.items(), key=lambda v: -site_value(b, v[0], prices(g)))[:8])


def harvest_hint(g, cid):
    c = g.co[cid]
    if not c.harvesters or not g.has_home(cid):
        return ""
    L = ["Harvesters by number: " + ", ".join(f"{k} is a {x}+{y}" for k, (x, y) in enumerate(g.harv_xy(cid))) + ". Connected settlements: "
         + " | ".join(" ".join(comp) for comp in g.board.components(cid))]
    best = g.board.best_harvest(cid, g.harv_xy(cid), [g.sell_price(x) for x in range(5)], g.opt["visit_must_harvest"])
    if best:
        got = g.board.check_harvest(cid, g.harv_xy(cid), best, g.opt["visit_must_harvest"])[1]
        L.append(f"The harvest worth most at today's prices: {bag(got)}.")
    return "\n".join(L)


def robber(g):
    """The bandit variant, as it stands."""
    h = g.board.robber
    where = f"on hex {h} ({GOODS[g.board.tiles[h]]}), which produces nothing" if h is not None else "off the island"
    bids = ", ".join(f"seat {s} ${n}" for s, n, _ in sorted(g.bribes, key=lambda b: (-b[1], b[2]))) or "none yet"
    return (f"BANDIT (a variant used in this game): it stands {where}. In every stock round but the first, on your turn, you may bribe it, or raise your bribe, "
            f"to any higher total; the money is set aside. At the end of the round the highest bribe is paid and the rest returned (a tie goes to whoever reached it first), "
            f"and the winner moves the bandit to any hex, or leaves it, and then takes one good of their choice from a company with a marker in a settlement touching that hex, if any of them holds goods"
            + (", and gives it to any started company of their choice (their own, or anyone's but the one robbed)" if g.opt["robber_gives"] else "; it is removed from the game")
            + f". Bribes this round: {bids}. "
            "There are two reasons to bid on the bandit. One is to deny a rival a key good and gain one for yourself, though you must read the board to see whether a hex actually does that. "
            "The other is to protect yourself from having a key good taken and a hex's production denied. Weigh both when deciding whether and how much to bid, "
            "along with the cost: a bribe is set aside and can't buy shares this round, and bribing counts as an action for priority.")


def ask(g, q):
    """The question, and what can be answered."""
    s, k, R = q["seat"], q["kind"], g.rules
    if k == "auction":
        a, i = g.auc, g.auc["lot"]
        L = ["AUCTION. The privates are sold one at a time, in this order:"]
        for j, p in enumerate(R.privates):
            o = g.private_owner[j]
            L.append(f"  {j}: {p['name']} ${a['price'][j]}, pays ${p['pays']}. {p['text']} " + (f"SOLD to seat {o}." if a["sold"][j] else "NOW." if j == i else f"First bid: seat {g.opener(j)}."))
        b = a["bids"][i]
        L.append(f"{R.privates[i]['name']}: " + (f"the highest bid is ${b[-1][1]}, by seat {b[-1][0]}." if b else f"no bid yet. If nobody bids it gets $5 cheaper; at $0 seat {g.opener(i)} must take it.")
                 + f" Out of it: {', '.join(f'seat {x}' for x in a['out']) or 'nobody'}. You are not, and may bid or pass; a pass puts you out of this one only.")
        return "\n".join(L) + "\nAnswers: " + show(g.legal()) + "\nA bid may be any whole amount from the one shown up to your cash."
    if k == "stock":
        L = ["YOUR STOCK ROUND TURN. Sell any shares first, then buy one or start one company, which ends your turn. pass ends it too."]
        if g.question().get("bought"):
            L = [f'YOUR STOCK ROUND TURN. You have bought. You may now bribe the bandit, {{"do":"bribe","total":N}}, a total above your ${g.bribe_of(s)}, from your ${g.cash[s]}, or pass to end your turn (after buying, that is not a pass).']
            return "\n".join(L)
        if g.must_sell(s):
            L.append(g.sell_down_why(s)[0].upper() + g.sell_down_why(s)[1:] + ".")
        L.append("You may: " + short_stock(g, s))
        if g.opt["robber"] and g.sr >= 2:
            L.append(f'You may also bribe the bandit as the last action of your turn, after any sale or purchase, or instead of passing: {{"do":"bribe","total":N}}, a total above your ${g.bribe_of(s)}, from your ${g.cash[s]}. A bribe ends your turn and is not a pass.')
        return "\n".join(L)
    if k == "robber":
        hold = "; ".join(f"hex {h}: {', '.join(f'{c} ({bag(g.co[c].goods)})' for c in g.robbed(h))}" for h in range(len(g.board.tiles)) if g.robbed(h))
        return ("You won the bandit. Put it on any hex, which then produces nothing for every company, or leave it where it is, or take it off the island. Hexes: "
                + "; ".join(f"hex {h} {GOODS[x]}" for h, x in enumerate(g.board.tiles)) + ". Wherever it ends, if a company with a marker in a settlement touching that hex holds goods, "
                "you must also pick one such company and one good it holds, " + ("and a started company to give it to (to): " + ", ".join(c for c, x in g.co.items() if x.floated) + ". " if g.opt["robber_gives"] else "which is removed. ")
                + "Companies that could lose a good: " + (hold or "none") + "."
                + ('\nAnswers: {"do":"move","hex":7}  {"do":"move","hex":7,"co":"HH","good":"iron","to":"TW"}  {"do":"move","hex":null}' if g.opt["robber_gives"]
                   else '\nAnswers: {"do":"move","hex":7}  {"do":"move","hex":7,"co":"HH","good":"iron"}  {"do":"move","hex":null}'))
    if k == "consent":
        by = f"Seat {q['by']}, president of {q['co']}, offers you"
        if q["deal"] == "goods":
            o, c = q["with"], q["co"]
            pay = q["pay"]
            m = f"{c} pays {o} ${pay}" if pay > 0 else f"{o} pays {c} ${-pay}" if pay < 0 else "no money"
            return (f"{by} (as president of {o}): {c} gives {o}: {bag(q['give'])}. {o} gives {c}: {bag(q['take'])}. Money: {m}. "
                    + ("This is new harvest: the money goes into what it pays or withholds. " if g.turn["step"] == "sell" else "")
                    + (f'They say: "{q["say"]}" ' if q["say"] else "") + '\nAnswers: {"do":"accept"} or {"do":"refuse","say":"..."}')
        if q["deal"] == "harvester":
            return f"{by}: {q['co']} buys a {q['phase']}-harvester from {q['with']} for ${q['price']}. \"{q['say']}\"\nAnswers: " + '{"do":"accept"} or {"do":"refuse"}'
        p, a = R.privates[q["private"]], q["act"]
        what = ", ".join(f"{k}: {v}" for k, v in a.items() if k in ("good", "take", "at", "marker"))
        who = (f"Seat {q['by']}, president of {q['co']}, asks to use YOUR private {p['name']} for {q['co']}, which closes it" if s == q["owner"]
               else f"Seat {q['by']} offers to use their {p['name']} for your company {q['to']}")
        return f"{who} ({what}). {p['text']} \"{q['say']}\"\nAnswers: " + '{"do":"accept"} or {"do":"refuse"}'
    if k == "discard":
        hs = g.co[q["co"]].harvesters
        return f"{q['co']} is over its limit of {g.limit()}. Discard one: " + ", ".join(f"n={i} is a {faces(g, [h])}" for i, h in enumerate(hs)) + '\nAnswers: {"do":"discard","n":0}'
    if k == "forced":
        short = R.harvesters[q["harvester"]]["price"] - g.co[q["co"]].cash - g.cash[s]
        return (f"{q['co']} must buy a harvester and you, its president, are ${short} short. Sell shares of other companies (if you can't raise it, {q['co']} closes): "
                + ", ".join(f"{c} up to {m} at ${g.price(c)}" for c, m in g.forced_sales(q["co"], s)) + '\nAnswers: {"do":"sell","co":"XX","n":1}')
    cid, t = q["co"], g.turn
    c = g.co[cid]
    L = [f"YOU OPERATE {cid}. Treasury ${c.cash}. Goods: {bag(c.goods)}. Harvesters: {faces(g, c.harvesters)}."]
    if t["step"] == "trade":
        L.append(("It hasn't built yet." if not t["built"] else "It has built; trading is over.") + (" It MUST build its home now." if g.must_build_home(cid) else ""))
        if not t["built"]:
            L.append(network(g, cid))
        L.append(harvest_hint(g, cid))
        L.append(price_moves(g, cid))
        L.append("Next: buy/sell/deal, then build (one), then harvest and sell some of it, then pay or withhold ({\"do\":\"pay\"} also when there was no harvest), then harvesters, then end. One plan can hold all of it.")
    elif t["step"] == "sell":
        L.append(f"Harvested and unsold: {bag(t['got'])}. Sold so far: ${t['sold']}. Sell what you like of it, then pay (all) or withhold (all).")
        L.append(price_moves(g, cid))
    else:
        why = g.why_not_harvester(cid)
        h = R.harvesters[g.on_sale()]
        L.append(f"The dividend is done: no more trading, building or harvesting this turn. Only harvesters, then end. Next harvester: {'/'.join(h['faces'])} ${h['price']}" + (f" (not possible: {why})" if why else "")
                 + ("" if c.harvesters else ". It has none and MUST get one: treasury, then its goods, then your own cash and shares.")
                 + (f" It holds {sum(c.goods)} goods and may keep {g.storage()}: give up the rest before ending." if sum(c.goods) > g.storage() else ""))
    L.append(usable(g, cid, s))
    return "\n".join(x for x in L if x)


def needs(c):
    """A cap in words: each settlement counts once."""
    t, k, a = c["towns"], c["cities"], c["all"]
    tc = f"{t} town{'' if t == 1 else 's'} or cit{'y' if t == 1 else 'ies'}"
    city = f"{k} {'city' if k == 1 else 'cities'}"
    if a > t:
        return f"{a} settlements, at least {t} of them towns or cities" + (f" and {k} of them cities" if k else "")
    return tc + (f", at least {k} of them {'a city' if k == 1 else 'cities'}" if k else "")


def cap(g, cid):
    """What the company may not enter yet, and what it lacks."""
    c = g.rules.ceiling(g.levels(cid))
    return f"Price cap: can't enter ${c['from']} or more without markers in {needs(c)}." if c else "Price cap: none."


def price_moves(g, cid):
    """What each payout would do to the share price, since it is easy to get wrong."""
    c, R, p = g.co[cid], g.rules, g.price(cid)

    def to(n):
        there = g.moved(cid, n)
        return "B: the company closes" if there[1] < 0 else f"${R.cells[there][0]}" + (" (held by its cap)" if R.moved(c.cell, n) != there else "")
    up = lambda x: -(-x // 10) * 10
    return (f"Share price ${p}. Paying nothing or withholding moves it left to {to(-1)}, even if goods are kept to sell later; paying $10 to ${up(p) - 10} leaves it; "
            f"${up(p)} or more moves it right to {to(1)}; ${up(2 * p)} or more, twice, to {to(2)}.")


def usable(g, cid, seat):
    """The privates whose abilities could be used now, whose they are and what they do."""
    said = []
    for i, p in enumerate(g.rules.privates):
        o = g.private_owner[i]
        if isinstance(o, int) and not isinstance(o, bool):
            now = "" if g.why_not_use(i) is None else f" (not in this phase: phases {p['from']} to {p['until']})"
            said.append(f"private {i} {p['name']}, {'yours' if o == seat else f'of seat {o}, who must agree'}{now}: {p['text']}")
    if not said:
        return ""
    return "PRIVATES still unused (" + ("each pays until phase 5" if g.phase_number() < 5 else "none pays any more") + "): " + " ".join(said)


def show(acts):
    import json
    return "  ".join(json.dumps(a, separators=(",", ":")) for a in acts)


def short_stock(g, s):
    L = []
    if not g.must_sell(s):
        L.append('{"do":"pass"}')
    for c in g.co.values():
        for src in ("ipo", "pool"):
            if g.why_not_buy(c.id, s, src) is None:
                L.append(f'{{"do":"buy","co":"{c.id}","from":"{src}"}} costs ${c.par if src == "ipo" else g.price(c.id)}')
        if g.sr > 1 and g._max_sale(c.id, s):
            L.append(f'{{"do":"sell","co":"{c.id}","n":1}} up to {g._max_sale(c.id, s)} at ${g.price(c.id)} each')
    new = [c for c in g.co if g.why_not_par(c, s, PAR_VALUES[0]) is None]
    pars = [p for p in PAR_VALUES if new and g.why_not_par(new[0], s, p) is None]
    if new:
        L.append(f'{{"do":"par","co":"{new[0]}","par":{pars[0]}}} for {"/".join(new)}, par {"/".join(map(str, pars))} (costs twice par)')
        if open_homes(g):
            L.append(open_homes(g))
    return "; ".join(L)
