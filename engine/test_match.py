"""The runner, with stand-ins for claude: no model is called. python3 engine/test_match.py"""
import json
import os
import re
import random
import stat
import tempfile
from pathlib import Path

import match as M
import seats as S
import view
from bots import Greedy, Mixed, play
from game import Game
from test_engine import do_turns, eq, own, started, state
from board import GOODS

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
    long = S.Claude(call=lambda *a: ({"plan": [{"do": "pass"}], "why": "", "note": "word " * 2000}, dict(USE)))
    eq(len(long.plan(m.g, m.g.question(), {"news": [], "note": "", "error": ""})["note"]), S.NOTE_CHARS, "a note is cut to length")
    assert S.NOTE_CHARS >= 400 * 7, "which leaves room for what the instructions allow"
    assert "YOUR ANSWERS SO FAR WEREN'T POSSIBLE" in b.seen[1][1], "it is told why"
    eq("YOUR ANSWERS SO FAR" in b.seen[0][1], False, "not before")
    # paused between tries: the count isn't lost, though a restart begins again
    b = Brain(3, wrong=1.0)
    m = new("wrong2", [{"model": "opus"}, "greedy", "greedy", "greedy"], b, seed=1)
    m.run(2)
    eq(any(d["seat"] == 0 for d in m.decisions), False, "undecided")
    m.run(1)
    eq("YOUR ANSWERS SO FAR" in b.seen[2][1], True, "still told")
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


def t_meant():
    """What they plainly mean is taken, and nothing more. The cases are from the first Opus game."""
    def case(plan, **kw):
        m = new("meant", ["greedy"] * 4, seed=2) if not (T / "meant").exists() else again("meant")
        m.g = started(**kw)
        return m, m.try_plan(plan, m.g.question())
    village = [{"do": "buy", "good": x, "n": 1} for x in ("iron", "bread", "meat")] + [{"do": "village", "at": "c08"}]
    spot = started(home=False).village_sites("TW")[0]
    village[-1]["at"] = spot
    buy, end, pay = {"do": "harvester", "face": "1"}, {"do": "end"}, {"do": "pay"}
    for plan in (village + [buy, end], village + [{"do": "withhold"}, buy, end], village + [pay, buy, end]):
        m, (done, why) = case(plan, home=False)
        eq((done, why), (village + [pay, buy, end], None), "pay nothing, said or not")
    m, (done, why) = case([{"do": json.dumps(a)} for a in village] + [pay, buy, end], home=False)
    eq(done, village + [pay, buy, end], "actions written inside their names")
    m, (done, why) = case([buy, end], home=False)
    eq(done, None, "but a home isn't built for it")
    assert "must build its home" in why, why
    # with a harvester it might have harvested: that is for it to say
    m = again("meant")
    m.g = started()
    m.g.co["TW"].harvesters = [[0, 0]]
    q = m.g.question()
    for plan in ([end], [buy, end]):
        done, why = m.try_plan(plan, q)
        eq(done, None, "its harvest isn't given up for it")
    done, why = m.try_plan([{"do": "withhold"}, end], q)
    eq(done, [pay, end], "withholding nothing is paying nothing")
    m.g.apply({"do": "harvest"})
    k = next(i for i in range(5) if m.g.turn["got"][i])
    done, why = m.try_plan([{"do": "sell", "good": view.GOODS[k], "n": 1}, {"do": "withhold"}, end], q)
    eq([a["do"] for a in done], ["sell", "withhold", "end"], "but withholding something is withholding it")
    for bad in ({"do": "{"}, {"do": "{}"}, {"do": "[1]"}, {"do": '{"do": 3}'}, "x", None, {"do": '"pay"'}):
        eq(m.try_plan([bad], q)[0], None, f"no sense is made of {bad}")
    # every refused answer comes back, each with its plan
    b = Brain(3)
    plans = [[{"do": "fly"}], [{"do": "swim"}], [{"do": "pass"}]]
    seen = []

    def call(system, prompt, *a):
        seen.append(prompt)
        return {"plan": plans[len(seen) - 1] if len(seen) <= 3 else [{"do": "pass"}], "why": "", "note": ""}, dict(USE)
    m = M.Match.new("refused", [{"model": "opus"}] * 4, root=T, books=T / "books", call=call, seed=1)
    m.run(3)
    assert "fly" not in seen[0] and '1. [{"do": "fly"}]' in seen[1] and "fly isn't possible now" in seen[1], seen[1][-300:]
    assert '1. [{"do": "fly"}]' in seen[2] and '2. [{"do": "swim"}]' in seen[2] and "swim isn't possible now" in seen[2], seen[2][-400:]
    eq("fallback" in m.decisions[0], False, "and the third was accepted")
    m.run(1)
    assert "fly" not in seen[3], "the next question starts clean"
    cs = M.read_lines(m.root / "calls.jsonl")
    eq([c["error"] for c in cs[:3]], ['action 1, {"do": "fly"}: fly isn\'t possible now', 'action 1, {"do": "swim"}: swim isn\'t possible now', None], "each call has its own error on record")


def t_news():
    b = Brain(2)
    m = new("news", [{"model": "opus"}] * 4, b, seed=3)
    eq(M.Match.budget, 0, "no calls unless run() is told to allow some")
    m.run(60)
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


def t_replay():
    """The viewer: the same states, every reason and every word that was sent, and it never touches the match."""
    import replay as R
    import urllib.error
    import urllib.request
    import threading
    b = Brain(6, wrong=0.25)
    m = new("seen", [{"model": "opus", "goal": "Be <b>bold</b> </script><script>alert(1)</script>"}, "greedy", {"model": "haiku"}, "greedy"], b, seed=6)
    m.run(40, 99)
    files = {f.name: f.read_bytes() for f in m.root.iterdir()}
    r = R.Replay(m.root)
    eq({f.name: f.read_bytes() for f in m.root.iterdir()}, files, "looking changes no file")
    eq(state(r.g), state(m.g), "it ends where the match is")
    eq(len(r.steps), len(m.g.actions), "a step for every action")
    s = dict(r.first)
    g = Game(4, 6)
    for step, a in zip(r.steps, m.g.actions):
        g.apply(a)
        s.update(step["ch"])
        eq(s, R.snapshot(g), "the state after every step, from the changes alone")
    eq([x for step in r.steps for x in step["log"]], g.log, "each line of the log at its own step")
    heads = [x for x in r.steps if "why" in x]
    eq([x["d"] for x in heads], list(range(len(m.decisions))), "one head a decision")
    cs = M.read_lines(m.root / "calls.jsonl")
    eq(sum(len(x["tries"]) for x in heads), sum(not c["ok"] and c["n"] < len(m.decisions) for c in cs), "every rejected answer is shown, at its decision")
    for seat in (0, 2):
        eq([x["prompt"] for x in heads if x["seat"] == seat and x["prompt"]], [c["prompt"] for c in cs if c["seat"] == seat and c["ok"]], "with exactly what was sent")
        eq([t["error"] for x in heads if x["seat"] == seat for t in x["tries"]], [c["error"] for c in cs if c["seat"] == seat and not c["ok"] and c["n"] < len(m.decisions)], "and why it was rejected")
    sent = [x[1] for x in b.seen]
    eq([c["prompt"] for c in cs], sent, "what is on record is what the model got")
    eq(set(r.systems().values()), {x[0] for x in b.seen}, "the base text too")
    assert S.INSTRUCTIONS.read_text() in b.seen[0][0] and r.base() == b.seen[0][0], "which begins with instructions.md"
    eq({c["system"] for c in cs}, set(r.systems()), "each call says which")
    for x in heads:  # each under its own decision, whatever pauses came between
        eq([t["prompt"] for t in x["tries"]] + [x["prompt"]] * bool(x["prompt"]), [c["prompt"] for c in cs if c["n"] == x["d"]], "what was sent for it")
    # the page is one file, and nothing in the match can break out of it
    before = {f.name for f in m.root.iterdir()}
    out, _ = R.write(m.root)
    eq({f.name for f in m.root.iterdir()} - before, {"replay.html"}, "it adds only its page")
    html = out.read_text()
    eq(html.count("</script>"), 2, "no text ends the script")
    assert "<b>bold" not in html, "nor is a tag"
    body = html.split('<script id="data" type="application/json">')[1].split("</script>")[0]
    eq(json.loads(body)["goals"][0], "Be <b>bold</b> </script><script>alert(1)</script>", "but it is all there")
    for far in ("http://", "https://", "src=", "@import"):
        assert far not in html.replace(body, ""), f"the page needs {far}"
    # a half-written line, as the runner may be in the middle of one
    f = m.root / "decisions.jsonl"
    raw = f.read_bytes()
    f.write_bytes(raw + b'{"seat": 2, "ki')
    half = R.Replay(m.root)
    eq((state(half.g), f.read_bytes()), (state(m.g), raw + b'{"seat": 2, "ki'), "isn't read, and above all isn't removed")
    f.write_bytes(raw)
    # watching
    srv = R.server(m.root)
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    url = f"http://127.0.0.1:{srv.server_address[1]}"
    eq(srv.server_address[0], "127.0.0.1", "only this computer")

    def get(path, **h):
        return urllib.request.urlopen(urllib.request.Request(url + path, headers=h), timeout=20).read().decode()
    assert '"live":true' in get("/"), "the page knows it is live"
    n = len(r.steps)
    eq(json.loads(get(f"/new?{n}"))["steps"], [], "nothing new yet")
    m.run(6, 99)
    d = json.loads(get(f"/new?{n}"))
    eq(len(d["steps"]), len(m.g.actions) - n, "and then what was played since")
    eq(d["status"]["state"], "paused: 6 calls have been made", "and how it stands")
    r.update()
    eq(d["steps"], json.loads(json.dumps(r.steps[n:])), "the same as replaying it")
    for path, h in (("/match.json", {}), ("/../match.py", {}), ("/new?x", {}), ("/", {"Host": "evil.example"})):
        try:
            get(path, **h)
            raise AssertionError("served " + path)
        except urllib.error.HTTPError as e:
            assert e.code in (403, 404), e
    srv.shutdown()
    srv.server_close()
    # while it is thinking
    seen = []
    real = m.seats[0].call
    m.seats[0].call = m.seats[2].call = lambda *a: (seen.append(json.loads((m.root / "status.json").read_text())), real(*a))[1]
    m.run(3, 99)
    eq([(x["state"], x["seat"] in (0, 2), x["calls"]) for x in seen], [("asking", True, 0), ("asking", True, 1), ("asking", True, 2)], "who is being asked")
    m.seats[0].call = m.seats[2].call = lambda *a: 1 / 0
    try:
        m.run(3, 99)
        raise AssertionError("should have failed")
    except ZeroDivisionError:
        eq(json.loads((m.root / "status.json").read_text())["state"], "stopped by an error", "even a crash is told")
    # a game that today's rules don't allow
    ds = f.read_text().split("\n")
    bad = json.loads(ds[5])
    bad["actions"] = [{"do": "fly"}]
    f.write_text("\n".join(ds[:5] + [json.dumps(bad)] + ds[6:]))
    r = R.Replay(m.root)
    assert "Decision 6 can't be replayed" in r.problem, r.problem
    eq(max(x["d"] for x in r.steps), 4, "shown up to there")
    # a dividend says what it does to the price: the page shows the table after it
    for sold, hold, want in ((60, False, "pays $60: price stays $80"), (80, False, "pays $80: price $80 to $90"), (167, False, "pays $160: price $80 to $100"),
                             (0, False, "pays nothing: price $80 to $75"), (60, True, "withholds $60: price $80 to $75"), (9, False, "pays nothing: price $80 to $75")):
        g = started()
        g.turn["sold"] = sold
        w = R.words(g, "operate", {"do": "withhold" if hold else "pay"})
        eq(w, "TW " + want, "said before it is done")
        g._dividend("TW", hold)
        eq(w.split("$")[-1], str(g.price("TW")), "and it is what happens")
    g = started((("TW", 80), ("CC", 70)))
    deal = {"do": "deal", "with": "CC", "give": {"iron": 1}}
    eq([R.words(g, "operate", {**deal, **x}).split("takes none, ")[1] for x in ({"pay": -50}, {"pay": 5}, {})], ["is paid $50", "pays $5", "no money"], "who pays whom")
    # a first bid, one that joins and a raise are told apart
    g, said = Game(4, 3), []
    for x in ({"do": "bid", "bid": 20}, {"do": "bid", "bid": 25}, {"do": "pass"}, {"do": "pass"}, {"do": "bid", "bid": 40}, {"do": "pass"}):
        said.append(R.words(g, "auction", x))
        g.apply(x)
    eq(said, ["opens with $20 for Windfall ($5 over the least)", "joins with $25 for Windfall", "passes on Windfall", "passes on Windfall",
              "raises to $40 for Windfall ($10 over the least)", "passes on Windfall"], "each bid for what it is")
    # a private used: what, whose and for whom
    g = started((("TW", 80), ("CC", 70)))
    own(g, 0, 0), own(g, 1, 1), own(g, 3, 0)
    for a, w in (({"do": "use", "private": 0, "good": "iron"}, "TW uses Windfall: iron"), ({"do": "use", "private": 0, "good": "iron", "to": "CC"}, "TW uses Windfall: iron for CC"),
                 ({"do": "use", "private": 1, "take": {"iron": 2}}, "TW uses Importer of seat 1: 2 iron"), ({"do": "use", "private": 3, "at": ["c01-c04", "c04-c08"]}, "TW uses Highway Team: c01-c04 and c04-c08")):
        eq(R.words(g, "operate", a), w, "in words")
    # what an action sets off is told, after it: the private of a lone bidder, who wins a fight, and the rest
    def off(g, *acts):
        out = []
        for a in acts:
            n, k = len(g.stats), g.question()["kind"]
            g.apply(a)
            out.append(R.set_off(g, a, g.stats[n:], k))
        return out
    P, bid = {"do": "pass"}, lambda n: {"do": "bid", "bid": n}
    g = Game(4, 3)
    s = g.auc["seat"]
    eq(off(g, bid(20), P, bid(25), P, P), [[], [], [], [], [[(s + 2) % 4, "gets Windfall for $25"]]], "who gets it is told when the last drops out")
    g = started((("TW", 80), ("CC", 70)), cash=3000)
    g.turn["built"], g.left, g.co["CC"].harvesters = True, [0, 1, 1, 1, 1, 1, 12], [[0, 0], [0, 0], [1, 1]]
    got = off(g, {"do": "pay"}, {"do": "harvester", "face": "1+1"}, {"do": "harvester", "face": "2+1"}, {"do": "harvester", "face": "2+2"}, {"do": "harvester", "face": "3+2"})
    eq(got[1:], [[[None, "phase 2 begins"]], [[None, "phase 3 begins; the 1s rust: 2 of CC's"]], [[None, "phase 4 begins; the 2s rust: TW's, CC's"]],
                 [[None, "phase 5 begins; the privates stop paying"]]], "a phase, what rusts, and the privates")
    g = started()
    got = off(g, *[{"do": "pay"}, {"do": "harvester", "face": "1"}, {"do": "end"}])
    assert got[2][0][1].startswith("end of the round. Exported: 1 brick, 1 lumber, 1 meat, 1 bread, 1 iron. Prices: none moved"), got
    g = Game(4, 1)
    g.mode = "sr"
    g._start_sr()
    seat = g.question()["seat"]
    off(g, {"do": "par", "co": "HH", "par": 65})
    for _ in range(3):
        off(g, P)
    got = [off(g, {"do": "buy", "co": "HH", "from": "ipo"})[0] for _ in range(4)]
    eq(got[3], [[None, "HH floats with $650"]], "a float")
    # every kind of action of some strange games has its words
    for seed in range(4):
        g, ps = Game(4, seed), [Mixed(seed * 3 + k) for k in range(4)]
        while not g.over and len(g.actions) < 2500:
            q = g.question()
            a = ps[q["seat"]].decide(g, q)
            w = R.words(g, q["kind"], a)
            assert w and "None" not in w and "{" not in w, (a, w)
            g.apply(a)


def t_the_view():
    """Every question of some strange games can be put into words, says what can be done, and changes nothing."""
    kinds = set()
    for seed in range(5):
        g, ps, c = Game(4, seed), [Mixed(seed * 5 + k) for k in range(4)], S.Claude()
        while not g.over and len(g.actions) < 2500:
            q = g.question()
            before = state(g) if len(g.actions) % 40 == 0 else None
            if len(g.actions) % 4 == 0 or q["kind"] in ("consent", "forced", "discard" ):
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
    for k in (("auction", ""), ("stock", ""), ("consent", ""), ("forced", ""), ("discard", ""), ("operate", "trade"), ("operate", "sell"), ("operate", "buy")):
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
    # two roads in one build: what they reach is said
    g = started()
    say = view.network(g, "TW")
    assert "lays up to 2 of them, for one brick and one lumber together" in say and "Two roads together reach: c" in say, say
    import re as re_
    for x, y, c in re_.findall(r"(c\d\d-c\d\d)\+(c\d\d-c\d\d) to (c\d\d)", say):
        h = g.clone()
        h.co["TW"].goods = [1, 1, 0, 0, 0]
        h.apply({"do": "road", "at": [x, y]})
        assert c in h.village_sites("TW"), (x, y, c)
    for at in range(12):  # with a road already laid, a site one more road reaches isn't listed as needing two
        h = g.clone()
        h.board.roads.add(h.board.road_spots("TW")[at % len(h.board.road_spots("TW"))])
        near = {c for e in h.board.road_spots("TW") for c in e.split("-")}
        listed = set(re_.findall(r" to (c\d\d)", view.two_roads(h, "TW")))
        eq(listed & near, set(), "only what one road doesn't reach")
        eq(bool(listed), True, "and there is some")
    assert "Two roads" not in view.network(started(roads_per_build=1), "TW"), "not when a build is one road"
    own(g, 3, 0)
    assert "The company still makes its build action" in view.ask(g, g.question()), "what the Highway Team does is said to its owner"
    g = started()
    assert "LEFT TO BUILD, for everyone: 6 towns, 3 cities." in view.table(g, 0), "the supply is shown"
    g.board.sites[g.board.markers("TW")[0]][0] = 1
    assert "5 towns, 3 cities" in view.table(g, 0), "as it goes down"
    g = started()
    for c, lv, want in ((None, 0, "every town and city is on the island: 6 towns and 3 cities to go"), ("set", 1, "FULLY COLONIZED: after this set there is one more stock round"),
                        ("last", 1, "this is the LAST set")):
        g.colonized = c
        assert want in view.table(g, 0), want
    g.mode = "sr"
    assert "after this stock round comes the LAST set" in view.table(g, 0), "in the last stock round"
    eq(R_pieces := g.rules.pieces, [None, 6, 3], "six and three")
    assert "all 6 towns and all 3 cities" in S.INSTRUCTIONS.read_text() and "**6 towns and 3 cities**" in view.rules_text(), "as they are told"
    g = started()
    g.ors_played, g.sr, g.or_in_set, g.set_ors = 23, 10, 3, 3
    assert "Operating round: OR 23 (10.3), 3 of 3 in its set" in view.table(g, 0), view.table(g, 0)[:200]
    assert "none up two steps, under 3 up one, over 7 down one, 15 or more down two" in view.table(started(), 0), "how prices move"
    # the privates that could be used are said, and whose they are
    g = started((("TW", 80), ("CC", 70)))
    own(g, 1, 1), own(g, 3, 0)
    say = lambda: view.ask(g, g.question())
    assert "PRIVATES still unused (each pays until phase 5): private 1 Importer, of seat 1, who must agree (not in this phase: phases 3 to 8)" in say(), say()
    assert "private 3 Highway Team, yours: Close during the build step of a company you control. Lay up to 2 roads" in say(), say()
    g.phase = 1
    assert "(not in this phase" in say(), "the 2s are yellow"
    g.phase = 2
    assert "who must agree: Close during the turn of a company you control" in say(), say()
    g.phase = 4
    assert "(none pays any more)" in say(), say()
    g.private_owner[1] = g.private_owner[3] = "closed"
    assert "PRIVATES" not in say(), say()
    # and the two kinds of asking
    g = started((("TW", 80), ("CC", 70)))
    own(g, 0, 1)
    g.apply({"do": "use", "private": 0, "good": "iron", "say": "please"})
    assert 'asks to use YOUR private Windfall for TW, which closes it (good: iron)' in say() and '"please"' in say(), say()
    g = started((("TW", 80), ("CC", 70)))
    own(g, 0, 0)
    g.apply({"do": "use", "private": 0, "good": "iron", "to": "CC"})
    assert "Seat 0 offers to use their Windfall for your company CC (good: iron" in say(), say()
    g = started()
    eq(view.paid_lately(g, "TW"), "Hasn't operated yet.", "nothing yet")
    for sold, hold in ((0, False), (40, False), (57, False), (60, True), (80, False), (90, False)):
        g._dividend("TW", False) if not sold else (g.turn.update(sold=sold), g._dividend("TW", hold))
    eq(view.paid_lately(g, "TW"), "Paid a share, in its last 5 turns: $4, $5, $0 (withheld), $8, $9.", "what it has paid, the latest last")
    assert "in its last 5 turns: $4, $5" in view.table(g, 0), "and everyone sees it"
    g._fail("TW", "test")
    eq(view.paid_lately(g, "TW"), "Hasn't operated yet.", "a company started again starts afresh")
    # what each payout does to the share price, checked against doing it
    for par in (65, 75, 80, 100):
        g = started((("TW", par),))
        line = view.price_moves(g, "TW")
        c, p = g.co["TW"], g.price("TW")
        n = [int(x) for x in __import__("re").findall(r"\$(\d+)", line)]
        price, left, low, high, right_at, right, twice_at, twice = n
        where = lambda paid: R_.cells[g.moved("TW", R_.steps(paid, p))][0]
        R_ = g.rules
        eq((price, left, right, twice), (p, where(0), where(right_at), where(twice_at)), "where it goes")
        eq([R_.steps(x, p) for x in (0, low, high, right_at, twice_at - 10, twice_at)], [-1, 0, 0, 1, 1, 2], f"at exactly these payouts ({line})")
    assert "Share price $" in view.ask(g, g.question()), "shown when trading"
    g.co["TW"].cell = (7, 0)
    assert "left to B: the company closes" in view.price_moves(g, "TW"), "and the edge"
    # caps, in the table and in what a payout would do
    g = started((("TW", 100),))
    site = g.board.markers("TW")[0]
    for level, words in ((0, "can't enter $110 or more without markers in 1 town or city."), (1, "can't enter $140 or more without markers in 2 towns or cities.")):
        g.board.sites[site][0] = level
        assert words in view.table(g, 0), words
        eq("held by its cap" in view.price_moves(g, "TW"), level == 0, "and the payout says so")
        import replay
        g.turn["step"], g.turn["sold"] = "sell", 100
        assert replay.words(g, "operate", {"do": "pay"}).endswith("price stays $100" if level == 0 else "price $100 to $110"), "and the viewer's line"
    for c_, words in zip(g.rules.ceilings, ("1 town or city", "2 towns or cities", "3 towns or cities, at least 1 of them a city", "4 settlements, at least 3 of them towns or cities and 2 of them cities")):
        eq(view.needs(c_), words, "in words")
    told = Path(view.__file__).with_name("instructions.md").read_text()
    for c_ in g.rules.ceilings:
        assert f"${c_['from']}" in told, "the instructions know every cap"
    assert "caps should influence what you pay out" in told
    # what a place adds for the company itself, and homes in open slots
    g = started((("TW", 80), ("CC", 70)), cash=1000)
    g.co["TW"].harvesters = [[2, 0], [3, 0]]
    home = g.board.markers("TW")[0]
    geo = g.rules.geo
    g.board.roads |= set(geo.edges)
    far = next(c for c in geo.corners if g.board.free_corner(c) and len(geo.touch[c]) == 3 and c not in geo.adj[home])
    g.board.sites[far] = [1, ["CC"]]
    g.phase = 2
    line = view.gain(g, "TW", far)
    n0, n1 = (int(x) for x in re.findall(r"harvest (\d+) to (\d+) goods", line)[0])
    assert n1 > n0 and "its cap $110 to $140" in line, line
    assert f"{far} $100 to CC (TW's harvest" in view.network(g, "TW"), view.network(g, "TW")
    bare = started()
    bare.board.sites[far] = [1, ["CC"]]
    eq(view.gain(bare, "TW", far), "its cap $110 to $140", "no harvesters: only the cap")
    assert f"town {far}" in view.open_homes(g) and "$100 to CC" in view.open_homes(g), view.open_homes(g)
    assert "may take a slot first" in view.open_homes(g), "who chooses first is said"
    g.phase = 0
    eq(view.open_homes(g), "", "none in yellow")
    # the bandit, in the viewer: opening, raising, winning, moving
    import replay as RP
    g = started(robber=True)
    do_turns(g)
    said = []
    for act in ({"do": "bribe", "total": 20}, {"do": "pass"}, {"do": "bribe", "total": 30}, {"do": "pass"}):
        said.append(RP.words(g, "stock", act))
        g.apply(act)
    while g.question()["kind"] == "stock":
        n, pre, k = len(g.stats), [list(b) for b in g.bribes], g.question()["kind"]
        g.apply({"do": "pass"})
        off = RP.set_off(g, {"do": "pass"}, g.stats[n:], k, pre)
    eq(said[0], "opens the bidding for the bandit at $20", "an opening bid")
    assert said[2].startswith("bids $30 for the bandit (highest of the others: seat ") and said[2].endswith(", $20)"), said[2]
    assert any(x[1].startswith("wins the bandit for $30, paid to the bank; seat ") and x[1].endswith("$20 comes back") for x in off), off
    q = g.question()
    eq(RP.words(g, "robber", {"do": "move", "hex": 4}), f"puts the bandit on hex 4 ({GOODS[g.board.tiles[4]]})", "the first time")
    g.apply({"do": "move", "hex": 4})
    eq(RP.words(g, "robber", {"do": "move", "hex": 4}), f"leaves the bandit on hex 4 ({GOODS[g.board.tiles[4]]})", "or leaves it")
    eq(RP.words(g, "robber", {"do": "move", "hex": 5}), f"moves the bandit from hex 4 ({GOODS[g.board.tiles[4]]}) to hex 5 ({GOODS[g.board.tiles[5]]})", "or moves it")
    # the bandit, when used
    g = started(robber=True)
    assert "BANDIT (a variant used in this game): it stands off the island" in view.table(g, 0), "said when used"
    assert "BANDIT" not in view.table(started(), 0), "and not otherwise"
    # the auction, as it is shown
    g = Game(4, 3)
    a, text = g.auc["seat"], lambda: view.ask(g, g.question())
    assert f"Windfall: no bid yet. If nobody bids it gets $5 cheaper; at $0 seat {a} must take it. Out of it: nobody." in text(), text()
    assert f"1: Importer $30, pays $10." in text() and f"First bid: seat {(a + 1) % 4}." in text(), text()
    g.apply({"do": "bid", "bid": 25})
    g.apply({"do": "pass"})
    assert f"the highest bid is $25, by seat {a}. Out of it: seat {(a + 1) % 4}." in text() and '{"do":"bid","bid":30}' in text(), text()
    # every example in the instructions is an action the engine knows, and the facts in them are the data's
    text, at, seen = S.INSTRUCTIONS.read_text(), 0, []
    while (at := text.find('{"do"', at)) >= 0:
        a, n = json.JSONDecoder().raw_decode(text[at:])
        seen.append(a["do"])
        kinds_ = [k for k in ("auction", "stock", "operate", "consent", "discard", "forced", "robber") if hasattr(Game, f"_{k}_{a['do']}")]
        assert kinds_, a
        at += n
    known = {n.split("_", 2)[2] for n in dir(Game) for k in ("auction", "stock", "operate", "consent", "discard", "forced", "robber") if n.startswith(f"_{k}_")}
    eq(set(seen), known, "every action has an example")
    R = g.rules
    for fact in ("three times what it pays", "until phase 5", "($130 to $200)", f"storage is {R.harvesters[0]['storage']}, {R.harvesters[2]['storage']} or {R.harvesters[4]['storage']}",
                 f"fewer than {R.rise}, up one", "none, up two steps", f"more than {R.fall}, down one", f"{R.fall2} or more, down two", "3+2/2+3, 4+2/3+3, 4+4"):
        assert fact in text, fact
    draft = view.rules_text()
    for i, p in enumerate(R.privates):
        assert f"| {i} | {p['name']} | ${p['face']} | ${p['pays']} |" in draft, p["name"]
        assert f'"private":{i}' in text and p["name"] in text, p["name"]
    for gone in ("Private 5", "Private 6", "buy in your", "be bought in,", "twice its face", "cheapest private"):
        assert gone not in text and gone not in draft, gone
    eq([h["faces"] for h in R.harvesters if h["phase"] >= 5], [["3+2", "2+3"], ["4+2", "3+3"], ["4+4"]], "the permanent ones")
    assert all(h["rusts"] not in (5, 6, 8) for h in R.harvesters), "which never rust"
    t = view.rules_text()
    for bad in ("[CHECK]", "[OPEN]", "designer", "playtest-sheet", "design-plan"):
        assert bad not in t, bad
    for part in ("the last one left gets it for their bid", "Companies can't own or buy privates", "## 1. Object", "## 12. End of game", "Withheld proceeds", "Full capitalization"):
        assert part in t, part


if __name__ == "__main__":
    for name, f in list(globals().items()):
        if name.startswith("t_"):
            f()
            print("ok", name[2:].replace("_", " "))
