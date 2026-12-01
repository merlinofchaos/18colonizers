"""The runner, with stand-ins for claude: no model is called. python3 engine/test_match.py"""
import json
import os
import random
import stat
import tempfile
from pathlib import Path

import match as M
import seats as S
import view
from bots import Greedy, Mixed, play
from game import Game
from test_engine import eq, started, state

T = Path(tempfile.mkdtemp(prefix="match-"))
USE = {"input": 10, "cache_write": 1, "cache_read": 5, "output": 20, "ms": 1000, "models": ["stand-in"]}


class Brain:
    """Answers like claude would, by asking a bot about the match's own game. `wrong` of its answers are broken."""

    def __init__(self, seed=0, wrong=0.0, whole=True):
        self.bot, self.r, self.wrong, self.whole, self.m, self.seen, self.n = Greedy(seed), random.Random(seed), wrong, whole, None, [], 0

    def __call__(self, system, prompt, schema, model, effort):
        self.n += 1
        self.seen.append((system, prompt, schema, model, effort))
        if schema is S.REVIEW:
            return {"notebook": "lesson " * 2000}, dict(USE)
        if self.r.random() < self.wrong:
            return self.r.choice([None, {}, {"plan": []}, {"plan": "pass"}, {"plan": [{"do": "fly"}]}, {"plan": [{"do": "pay"}, {"do": "pay"}, {"do": "pay"}]},
                                  {"plan": ["x"]}, {"plan": [{"do": "sell", "good": "gold", "n": 1}]}, {"plan": [{"x": 1}]}]), dict(USE)
        g, plan = self.m.g.clone(), []
        q = g.question()
        while g.question() and (g.question()["seat"], g.question()["kind"], g.question().get("co")) == (q["seat"], q["kind"], q.get("co")):
            a = self.bot.decide(g, g.question())
            plan.append(a)
            g.apply(a)
            if not self.whole or len(plan) > 40 or q["kind"] != "operate" or a["do"] == "end":
                break
        return {"plan": plan, "why": "because", "note": f"note {self.n}"}, dict(USE)


def new(name, seats, brain=None, **kw):
    m = M.Match.new(name, seats, root=T, books=T / "books", **({"call": brain} if brain else {}), **kw)
    if brain:
        brain.m = m
    return m


def again(name, brain=None):
    m = M.Match(name, T, books=T / "books", **({"call": brain} if brain else {}))
    if brain:
        brain.m = m
    return m


OPUS = {"model": "opus", "effort": "high", "goal": "Corner iron.", "notebook": "ann"}


def t_bots():
    m = new("bots", ["greedy"] * 4, seed=2)
    eq(m.run(), "over", "a whole game of bots, with no calls allowed")
    eq(state(again("bots").g), state(m.g), "replayed from disk")
    eq(any("auto" in d for d in m.decisions), True, "some decisions made themselves")


def t_whole_game_in_pieces():
    b = Brain(1, wrong=0.1)
    m = new("pieces", [OPUS, "greedy", {"model": "haiku"}, "greedy"], b, seed=4)
    eq(m.run(0), "paused: 0 calls have been made", "nothing is called unless it is allowed")
    eq(b.n, 0, "really nothing")
    out, rounds = "", 0
    while out != "over":
        m = again("pieces", b)
        before = b.n
        out = m.run(60)
        assert b.n - before <= 60, "over its budget"
        rounds += 1
        eq(state(again("pieces", b).g), state(m.g), "what is on disk is what was played")
        assert rounds < 200, m.summary()
        b.m = m
    cs = M.read_lines(T / "pieces" / "calls.jsonl")
    eq(len(cs), b.n, "every call is on record")
    eq(any(not c["ok"] for c in cs), True, "including the bad ones")
    eq({c.get("output") for c in cs}, {20}, "with its tokens")
    eq(sum("fallback" in d for d in m.decisions) < len(m.decisions) / 10, True, "few fallbacks at 10% wrong")
    assert "illegal or empty" in m.summary() and "stand-in" in m.summary(), m.summary()
    # the notebook
    d = json.loads((T / "books" / "ann.json").read_text())
    eq(len(d["text"].split()) <= S.NOTEBOOK_WORDS * 1.5, True, "cut to length")
    eq(d["rules"], M.rules_version(), "with the rules it was written under")
    n = b.n
    eq(again("pieces", b).run(60), "over", "over stays over")
    eq(b.n, n, "and is reviewed once")
    sys_, prompt, _, model, effort = b.seen[0]
    eq((model, effort), ("opus", "high"), "its model and effort")
    for part, text in ((sys_, "## 4. Stock round"), (sys_, "c54"), (prompt, "Corner iron."), (prompt, "AUCTION"), (prompt, "(YOU)")):
        assert text in part, text
    assert any("YOUR NOTE TO YOURSELF: note " in x[1] for x in b.seen), "its note comes back"
    assert any("SINCE YOUR LAST DECISION:\nnothing" not in x[1] for x in b.seen), "and the news"
    for bad in ("design-plan", "playtest-sheet", "halsey", "logrus", "/Users/"):
        assert all(bad not in (x[0] + x[1]).lower() for x in b.seen), f"{bad} reached an agent"
    # the next game starts with it
    b2 = Brain(1)
    m = new("next", [OPUS, "greedy", "greedy", "greedy"], b2, seed=5)
    m.run(1)
    assert "YOUR NOTEBOOK, from earlier games:\nlesson" in b2.seen[0][1], b2.seen[0][1][:400]
    again("next", b2).run(1)
    assert "YOUR NOTEBOOK, from earlier games:\nlesson" in b2.seen[-1][1], "still, when it goes on"
    (T / "books" / "ann.json").write_text(json.dumps({"rules": "x", "text": "rewritten elsewhere"}))
    again("next", b2).run(1)
    assert "from earlier games:\nlesson" in b2.seen[-1][1], "all the same"
    assert "rewritten elsewhere" not in b2.seen[-1][1], "a match under way keeps the notebook it began with"
    m = new("old", [OPUS, "greedy", "greedy", "greedy"], b2, seed=5)
    m.run(1)
    assert "OLDER RULES" in b2.seen[-1][1], "and is told when the rules have changed"


def t_wrong_answers():
    b = Brain(3, wrong=1.0)
    m = new("wrong", [{"model": "opus"}, "greedy", "greedy", "greedy"], b, seed=1)
    m.run(3)
    first = next(d for d in m.decisions if d["seat"] == 0)
    eq((b.n, first["tries"], "fallback" in first), (3, 3, True), "three tries, and then a bot answers")
    assert "YOUR LAST ANSWER WASN'T POSSIBLE" in b.seen[1][1], "it is told why"
    eq("YOUR LAST ANSWER" in b.seen[0][1], False, "not before")
    # paused between tries: the count isn't lost, though a restart begins again
    b = Brain(3, wrong=1.0)
    m = new("wrong2", [{"model": "opus"}, "greedy", "greedy", "greedy"], b, seed=1)
    m.run(2)
    eq(any(d["seat"] == 0 for d in m.decisions), False, "undecided")
    m.run(1)
    eq("YOUR LAST ANSWER" in b.seen[2][1], True, "still told")
    eq(next(d for d in m.decisions if d["seat"] == 0)["tries"], 3, "and it was the third")


def t_plans():
    m = new("plans", ["greedy"] * 4, seed=2)
    while not (m.g.mode == "or" and m.g.question()["kind"] == "operate" and m.g.turn["step"] == "buy" and not m.automatic(m.g.question())):
        m.step()
    before = state(m.g)
    q = m.g.question()
    done, why = m.try_plan([{"do": "harvester", "face": "1"}, {"do": "end"}, {"do": "pay"}, {"do": "fly"}], q)
    eq(done, [{"do": "harvester", "face": "1"}, {"do": "end"}], "a plan stops at the end of its turn")
    done, why = m.try_plan([{"do": "harvester", "face": "1"}, {"do": "fly"}], q)
    eq(done, None, "one bad action spoils it")
    assert why.startswith("action 2, "), why
    eq(state(m.g), before, "and nothing has happened")
    # the only company is next to operate again, in the next round: that is another question
    m.g = started()
    m.g.set_ors = 2
    m.g.turn["built"] = True
    m.g.apply({"do": "pay"})
    done, why = m.try_plan([{"do": "harvester"}, {"do": "end"}, {"do": "pay"}], m.g.question())
    eq(len(done), 2, "it doesn't run on into the next operating round")
    # and so is another kind of question to the same player
    m.g = started(cash=2000)
    m.g.turn["built"], m.g.left, m.g.phase = True, [0, 0, 0, 0, 1, 1, 12], 2
    m.g.co["TW"].harvesters = [[2, 0], [3, 0]]
    m.g.apply({"do": "pay"})
    done, why = m.try_plan([{"do": "harvester", "face": "3+2"}, {"do": "discard", "n": 0}], m.g.question())
    eq(done, [{"do": "harvester", "face": "3+2"}], "it stops where a discard is asked for")


def t_news():
    b = Brain(2)
    m = new("news", [{"model": "opus"}] * 4, b, seed=3)
    eq(M.Match.budget, 0, "no calls unless run() is told to allow some")
    m.run(25)
    news = {}
    for _, p, *_ in b.seen:
        seat = p[:20]
        part = p.split("SINCE YOUR LAST DECISION:\n")[1].split("\n\n")[0]
        if part != "nothing":
            news.setdefault(seat, []).append(part.split("\n"))
    eq(len(news), 4, "each seat hears")
    for seat, parts in news.items():
        lines = [x for part in parts for x in part]
        at, log = 0, m.g.log
        for x in lines:  # each line once, in the order it happened
            at = log.index(x, at) + 1


def t_deals():
    b = Brain(5)
    m = new("deals", [{"model": "opus"}] * 4, b, seed=2)
    while m.g.ors_played < 3:
        m.budget, m.calls = 10 ** 6, 0
        m.step()
    while not (m.g.mode == "or" and m.g.question()["kind"] == "operate" and m.g.turn["step"] == "trade"
               and any(sum(o.goods) and o.floated and o.president != m.g.question()["seat"] and m.g.has_home(o.id) for o in m.g.co.values())):
        m.step()
    q = m.g.question()
    o = next(o for o in m.g.co.values() if sum(o.goods) and o.floated and o.president != q["seat"] and m.g.has_home(o.id))
    k = next(i for i in range(5) if o.goods[i])
    offer = {"do": "deal", "with": o.id, "take": {view.GOODS[k]: 1}, "pay": 1, "say": "please <b>"}
    m.seats[q["seat"]].call = lambda *a: ({"plan": [offer, {"do": "pay"}], "why": "", "note": ""}, dict(USE))
    m.step()
    eq(m.decisions[-1]["actions"], [offer], "a plan stops at an offer")
    eq(m.g.question()["kind"], "consent", "and the other is asked")
    eq(m.g.question()["seat"], o.president, "its president")
    other = m.seats[o.president]
    seen = []
    other.call = lambda s, p, *a: (seen.append(p), ({"plan": [{"do": "refuse", "say": "never"}], "why": "", "note": ""}, dict(USE)))[1]
    m.step()
    assert 'They say: "please <b>"' in seen[0], seen[0][-500:]
    eq(m.g.question()["seat"], q["seat"], "back to the proposer")
    back = []
    m.seats[q["seat"]].call = lambda s, p, *a: (back.append(p), ({"plan": [{"do": "pay"}], "why": "", "note": ""}, dict(USE)))[1]
    m.budget, m.calls = 10 ** 6, 0
    m.step()
    assert "refuses" in back[0] and "never" in back[0], "who hears the answer"


def t_stops():
    m = new("stop", [{"model": "opus"}, "greedy", "greedy", "greedy"], Brain(1), seed=1)
    (T / "stop" / "STOP").write_text("")
    eq(m.run(9), "paused: there is a STOP file", "a STOP file")
    (T / "stop" / "STOP").unlink()

    def limit(*a):
        raise S.Stop("claude stopped: You've hit your session limit")
    m = again("stop", limit)
    n = len(m.decisions)
    eq(M.Match.dollars, 1.0, "a dollar, unless told otherwise")
    b = Brain(4)
    d = new("dollars", [{"model": "opus"}] * 4, lambda *a: (b(*a)[0], {**USE, "usd": 0.25}), seed=1)
    b.m = d
    eq(d.run(99, 0.6), "paused: the calls so far are estimated at $0.75, and the limit is $0.60", "it stops at so many dollars")
    eq(b.n, 3, "after the call that passed it")
    eq(d.run(1, 0.6), "paused: 1 calls have been made", "each run starts from nothing")
    assert "Estimated $1.000" in d.summary(), d.summary()
    eq(m.run(9), "paused: claude stopped: You've hit your session limit", "a usage limit pauses")
    eq(len(m.decisions), n, "and isn't an answer")
    # a crash in the middle of writing
    m = again("stop", Brain(1))
    m.seats[0].call.m = m
    m.run(5)
    f = T / "stop" / "decisions.jsonl"
    good = f.read_bytes()
    f.write_bytes(good + b'{"seat": 1, "kind": "au')
    m2 = again("stop")
    eq(state(m2.g), state(m.g), "a line cut off is dropped")
    eq(f.read_bytes(), good, "from the file too, so the next one starts on a line of its own")
    f.write_bytes(good[:-1])
    eq(len(again("stop").decisions), len(m.decisions) - 1, "even when only its end is missing")
    f.write_bytes(b"garbage\n" + good)
    for bad, part in ((lambda: again("stop"), "damaged in the middle"), (lambda: again("nothing"), "no match called")):
        try:
            bad()
        except S.Stop as e:
            assert part in str(e), e
        else:
            raise AssertionError("should have stopped: " + part)
    f.write_bytes(good)
    real, M.rules_version = M.rules_version, lambda: "other"
    try:
        again("stop")
        raise AssertionError("should have stopped: other rules")
    except S.Stop as e:
        assert "rules have changed" in str(e), e
    finally:
        M.rules_version = real


def fake(body):
    f = T / "claude"
    f.write_text("#!/usr/bin/env python3\nimport sys, os, json\n" + body)
    f.chmod(f.stat().st_mode | stat.S_IXUSR)
    return str(f)


def t_the_command():
    good = {"plan": [{"do": "pass"}], "why": "", "note": ""}
    c = fake('a = sys.argv[1:]\njson.dump({"a": a, "env": sorted(os.environ), "cwd": os.getcwd(), "files": os.listdir("."), "in": sys.stdin.read(),'
             f'"rules": open(a[a.index("--system-prompt-file") + 1]).read()}}, open({str(T / "seen.json")!r}, "w"))\n'
             f'print(json.dumps({{"is_error": False, "structured_output": {good!r}, "usage": {{"input_tokens": 3, "output_tokens": 4, "cache_read_input_tokens": 5,'
             ' "cache_creation_input_tokens": 6}, "total_cost_usd": 0.5, "duration_ms": 7, "num_turns": 1, "modelUsage": {"m": {}}}))')
    old = dict(os.environ)
    os.environ.update(ANTHROPIC_API_KEY="x", ANTHROPIC_AUTH_TOKEN="x", CLAUDE_CODE_OAUTH_TOKEN="x", CLAUDE_CODE_USE_BEDROCK="1", CLAUDECODE="1", anthropic_base_url="x")
    try:
        ans, use = S.call_claude("the rules", "the prompt", S.SCHEMA, "haiku", "low", c)
    finally:
        os.environ.clear()
        os.environ.update(old)
    d = json.loads((T / "seen.json").read_text())
    eq(ans, good, "the answer")
    eq((use["input"], use["output"], use["cache_read"], use["cache_write"], use["ms"], use["usd"], use["models"]), (3, 4, 5, 6, 7, 0.5, ["m"]), "the tokens")
    eq([e for e in d["env"] if e.upper().startswith(("ANTHROPIC", "CLAUDE"))], [], "no key, token or session reaches it")
    eq((d["in"], d["rules"], d["files"]), ("the prompt", "the rules", ["rules.txt"]), "only what it is sent")
    assert "18Settlers" not in d["cwd"], d["cwd"]
    a = d["a"]
    for x in ("--safe-mode", "--strict-mcp-config", "--no-session-persistence", "--disable-slash-commands", "-p"):
        assert x in a, x
    eq((a[a.index("--tools") + 1], a[a.index("--setting-sources") + 1], a[a.index("--model") + 1], a[a.index("--effort") + 1]), ("", "", "haiku", "low"), "no tools, no settings")
    eq([x for x in a if x in ("--bare", "--dangerously-skip-permissions")], [], "never these")
    for body, part in (('print(json.dumps({"is_error": True, "result": "You\'ve hit your weekly limit"}))', "weekly limit"), ('print("boo")', "claude said: boo"),
                       ('print(json.dumps({"is_error": False, "result": "x"})); sys.exit(1)', "claude stopped"), ("import time; time.sleep(9)", "no answer in 1 seconds")):
        try:
            S.call_claude("r", "p", S.SCHEMA, "haiku", "", fake(body), timeout=1)
            raise AssertionError("should have stopped: " + part)
        except S.Stop as e:
            assert part in str(e), e
    try:
        S.call_claude("r", "p", S.SCHEMA, "haiku", "", str(T / "nowhere"))
        raise AssertionError("should have stopped")
    except S.Stop as e:
        assert "couldn't run" in str(e), e
    eq(S.call_claude("r", "p", S.SCHEMA, "h", "", fake('print(json.dumps({"result": "{\\"plan\\": [1]}"}))'))[0], {"plan": [1]}, "an answer given as text")
    eq(S.call_claude("r", "p", S.SCHEMA, "h", "", fake('print(json.dumps({"result": "hm"}))'))[0], None, "or no answer")


def t_login():
    ok = {"loggedIn": True, "authMethod": "claude.ai", "apiProvider": "firstParty"}
    S.check_login(fake(f"print({json.dumps(ok)!r})"))
    for change in ({"loggedIn": False}, {"authMethod": "api_key"}, {"apiProvider": "bedrock"}, {"authMethod": None}):
        try:
            S.check_login(fake(f"print({json.dumps({**ok, **change})!r})"))
        except S.Stop:
            continue
        raise AssertionError(f"should have stopped: {change}")
    for c in (fake('print("not json")'), str(T / "nowhere")):
        try:
            S.check_login(c)
        except S.Stop:
            continue
        raise AssertionError("should have stopped")


def t_the_view():
    """Every question of some strange games can be put into words, says what can be done, and changes nothing."""
    kinds = set()
    for seed in range(5):
        g, ps, c = Game(4, seed), [Mixed(seed * 5 + k) for k in range(4)], S.Claude()
        while not g.over and len(g.actions) < 2500:
            q = g.question()
            before = state(g) if len(g.actions) % 40 == 0 else None
            if len(g.actions) % 4 == 0 or q["kind"] in ("consent", "forced", "discard", "privatepar"):
                text = c.prompt(g, q, {"news": g.log[-5:], "note": "", "error": ""})
                assert len(text) < 16000, len(text)
                kinds.add((q["kind"], g.turn["step"] if g.turn and q["kind"] == "operate" else ""))
                if q["kind"] == "stock":
                    for a in g.legal():
                        co = a.get("co")
                        assert co is None or co in view.short_stock(g, q["seat"]), a
            if before:
                eq(state(g), before, "looking changes nothing")
            g.apply(ps[q["seat"]].decide(g, q))
    g = started(cash=2000)
    g.turn["built"], g.left, g.phase = True, [0, 0, 0, 0, 1, 1, 12], 2
    g.co["TW"].harvesters = [[2, 0], [3, 0]]
    g.apply({"do": "pay"})
    g.apply({"do": "harvester", "face": "3+2"})
    text = S.Claude().prompt(g, g.question(), {"news": [], "note": "", "error": ""})
    assert "Discard one: n=0 is a 2+1, n=1 is a 3+1" in text, text[-300:]
    kinds.add((g.question()["kind"], ""))
    for k in (("auction", ""), ("stock", ""), ("privatepar", ""), ("consent", ""), ("forced", ""), ("discard", ""), ("operate", "trade"), ("operate", "sell"), ("operate", "buy")):
        assert k in kinds, f"never asked {k}"
    # where a home goes: two hexes first, how much and what they give, and where next
    g = started(home=False)
    h = view.homes(g, "TW")
    lines = [x for x in h.split("\n") if x.startswith("    c")]
    eq(len(lines), 12, "every 2-hex corner has a line")
    assert all("2 hexes, $" in x and "Two roads away: c" in x for x in lines), lines[0]
    ones = h.split("With only one hex, half the goods: ")[1]
    eq(ones.count("("), 18, "the others are named apart")
    from board import home_value
    vs = [home_value(g.board, x.split()[0], view.prices(g)) for x in lines]
    eq(vs, sorted(vs, reverse=True), "best first")
    assert "rarest first: brick 3, iron 3, lumber 4, bread 4, meat 5" in h, h[:700]
    g.turn["built"] = True
    g.turn["step"] = "buy"
    assert "no more trading, building or harvesting" in view.ask(g, g.question()), "what is over"
    t = view.rules_text()
    for bad in ("[CHECK]", "[OPEN]", "designer", "playtest-sheet", "design-plan"):
        assert bad not in t, bad
    for part in ("## 1. Object", "## 12. End of game", "Withheld proceeds", "Full capitalization"):
        assert part in t, part


if __name__ == "__main__":
    for name, f in list(globals().items()):
        if name.startswith("t_"):
            f()
            print("ok", name[2:].replace("_", " "))
