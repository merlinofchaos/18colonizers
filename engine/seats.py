"""Players for a match. A seat has plan(game, question, context) -> {"plan": [actions], "why": ..., "note": ...}."""
import json
import os
import shutil
import subprocess
import tempfile

import view
from bots import Greedy, Random

PROTOCOL = """You are one player in a game of 18Colonizers. You play to win: the most cash plus shares at market price at the end.
Everything on the table is open to everyone. Other seats are other players, and only what you put in "say" reaches them.

You are asked one question at a time and answer with a plan: a list of actions, done in order. For a company's operating turn, give the whole
turn in one plan when you can. The plan is tried first: if any action in it isn't legal, nothing happens, you are told which and why, and you
answer again. A plan stops when another player has to answer an offer, and you are asked again when they have.

ACTIONS (goods are brick, lumber, meat, bread, iron; money and amounts are whole numbers)
 Auction:   {"do":"buy"}  {"do":"bid","private":2,"bid":75}  {"do":"pass"}
 Par:       {"do":"par","par":75}  (when a private brings you a president's certificate)
 Stock:     {"do":"sell","co":"TW","n":2}  {"do":"buy","co":"TW","from":"ipo"} (or "pool")  {"do":"par","co":"HH","par":75}  {"do":"pass"}
 Operating, in this order:
  trade     {"do":"buy","good":"iron","n":1}  {"do":"sell","good":"meat","n":2}
            {"do":"deal","with":"CC","give":{"iron":1},"take":{"meat":1},"pay":10,"say":"..."}   pay is from you to them; negative means they pay you
            {"do":"private","private":1,"price":80}  {"do":"import2","take":{"iron":1,"brick":1}} (Importer)
  build one {"do":"road","at":"c01-c04"}  {"do":"village","at":"c12"}  {"do":"upgrade","at":"c12","marker":true}  {"do":"slot","at":"c12"}
            {"do":"free_roads","at":["c01-c04","c04-c08"]} (Roads)  {"do":"free_town","at":"c12"} (Builder)
            The goods must already be bought: building doesn't buy them.
  harvest   {"do":"harvest"} takes the most valuable harvest; {"do":"harvest","prefer":{"iron":60}} values goods your way;
            {"do":"harvest","visits":[[0,"c12",[3],[]]]} says it exactly: [harvester, corner, [hexes], [bonus goods]]
  sell it   {"do":"sell","good":"iron","n":1} (only the new harvest) or a deal giving goods, with negative pay;
            then {"do":"pay"} or {"do":"withhold"}. Without a harvest, {"do":"pay"} pays nothing.
  buy       {"do":"harvester","face":"1+1"}  {"do":"buy_harvester","with":"CC","phase":2,"price":100}
            {"do":"give","good":"meat","n":1} gives up goods over the storage limit
  end       {"do":"end"}
 Others:    {"do":"accept"}  {"do":"refuse","say":"..."}  {"do":"discard","n":0}

Answer with JSON: "plan" (the actions), "why" (one or two sentences on your reasons; nobody else sees it), and "note" (a short note to yourself,
returned to you next time in place of the last one: your plans, what others are up to, what you learned).

THE RULES

"""

SCHEMA = {"type": "object", "required": ["plan", "why", "note"], "additionalProperties": False, "properties": {
    "plan": {"type": "array", "minItems": 1, "items": {"type": "object", "required": ["do"], "properties": {"do": {"type": "string"}}}},
    "why": {"type": "string"}, "note": {"type": "string"}}}
REVIEW = {"type": "object", "required": ["notebook"], "additionalProperties": False, "properties": {"notebook": {"type": "string"}}}
NOTEBOOK_WORDS, NOTE_CHARS = 600, 1200


class Stop(Exception):
    """The match has to pause: a usage limit, a budget, a broken connection. Nothing is lost."""


class Bot:
    def __init__(self, bot):
        self.bot = bot

    def plan(self, g, q, ctx):
        return {"plan": [self.bot.decide(g, q)]}


class Human:
    def plan(self, g, q, ctx):
        print("\n" + "\n".join(ctx["news"]) + "\n\n" + view.table(g, q["seat"]) + "\n\n" + view.ask(g, q))
        if ctx["error"]:
            print("!! " + ctx["error"])
        line = input(f"seat {q['seat']}> an action or a list of them, as JSON (map, quit): ").strip()
        if line == "quit":
            raise Stop("the player quit")
        if line == "map":
            print(view.island(g))
            return self.plan(g, q, {**ctx, "news": [], "error": ""})
        try:
            a = json.loads(line)
        except ValueError as e:
            return {"plan": [], "bad": f"not JSON: {e}"}
        return {"plan": a if isinstance(a, list) else [a]}


def clean_env():
    """Nothing that could send a call to paid billing, or tie it to the session this runs from."""
    keep = {"CLAUDE_CONFIG_DIR"}
    return {k: v for k, v in os.environ.items() if k in keep or not k.upper().startswith(("ANTHROPIC", "CLAUDE"))}


def check_login(claude="claude"):
    """Only a claude.ai subscription will do."""
    try:
        r = subprocess.run([claude, "auth", "status"], env=clean_env(), capture_output=True, text=True, timeout=60)
        d = json.loads(r.stdout)
    except (OSError, ValueError, subprocess.TimeoutExpired) as e:
        raise Stop(f"couldn't read the sign-in state: {e}") from e
    if not d.get("loggedIn") or d.get("authMethod") != "claude.ai" or d.get("apiProvider") != "firstParty":
        raise Stop(f"not signed in with a claude.ai plan (it says {d.get('authMethod')}, {d.get('apiProvider')}), so nothing was run")


def call_claude(system, prompt, schema, model, effort, claude="claude", timeout=900):
    """One call with no tools, files, settings or memory: it knows only the text it is sent."""
    with tempfile.TemporaryDirectory(prefix="colonizers-") as d:
        sysfile = os.path.join(d, "rules.txt")
        with open(sysfile, "w") as f:
            f.write(system)
        cmd = [claude, "-p", "--model", model, "--output-format", "json", "--json-schema", json.dumps(schema), "--system-prompt-file", sysfile,
               "--tools", "", "--safe-mode", "--setting-sources", "", "--strict-mcp-config", "--disable-slash-commands", "--no-session-persistence"]
        if effort:
            cmd += ["--effort", effort]
        try:
            r = subprocess.run(cmd, input=prompt, cwd=d, env=clean_env(), capture_output=True, text=True, timeout=timeout)
        except subprocess.TimeoutExpired as e:
            raise Stop(f"no answer in {timeout} seconds") from e
        except OSError as e:
            raise Stop(f"couldn't run {claude}: {e}") from e
    try:
        out = json.loads(r.stdout)
    except ValueError as e:
        raise Stop(f"claude said: {(r.stdout + r.stderr).strip()[:400]}") from e
    if r.returncode or out.get("is_error"):
        raise Stop(f"claude stopped: {str(out.get('result') or out.get('subtype') or r.stderr)[:400]}")
    ans = out.get("structured_output")
    if ans is None:
        try:
            ans = json.loads(out.get("result") or "")
        except ValueError:
            ans = None
    u = out.get("usage") or {}
    return ans, {"input": u.get("input_tokens", 0), "cache_write": u.get("cache_creation_input_tokens", 0),
                 "cache_read": u.get("cache_read_input_tokens", 0), "output": u.get("output_tokens", 0),
                 "usd": out.get("total_cost_usd") or 0, "ms": out.get("duration_ms"), "turns": out.get("num_turns"), "models": sorted(out.get("modelUsage") or {})}


class Claude:
    def __init__(self, model="opus", effort="medium", goal="", notebook=None, call=call_claude):
        self.model, self.effort, self.goal, self.notebook, self.call = model, effort, goal, notebook, call

    def system(self, g):
        return PROTOCOL + view.rules_text() + "\n\n" + view.island(g)

    def prompt(self, g, q, ctx):
        P = [f"You are seat {q['seat']} of {g.n}."]
        if self.goal:
            P.append("YOUR CHARACTER: " + self.goal)
        if self.notebook and self.notebook["text"]:
            P.append(("YOUR NOTEBOOK, from earlier games" + ("" if self.notebook["same_rules"] else " (under OLDER RULES: check it against the rules above)"))
                     + ":\n" + self.notebook["text"])
        P.append("SINCE YOUR LAST DECISION:\n" + ("\n".join(ctx["news"]) or "nothing"))
        if ctx["note"]:
            P.append("YOUR NOTE TO YOURSELF: " + ctx["note"])
        P.append(view.table(g, q["seat"]))
        P.append(view.ask(g, q))
        if ctx["error"]:
            P.append("YOUR LAST ANSWER WASN'T POSSIBLE, and nothing was done: " + ctx["error"])
        return "\n\n".join(P)

    def plan(self, g, q, ctx):
        ans, use = self.call(self.system(g), self.prompt(g, q, ctx), SCHEMA, self.model, self.effort)
        ok = isinstance(ans, dict) and isinstance(ans.get("plan"), list) and ans["plan"]
        out = {"plan": ans["plan"] if ok else [], "why": str(ans.get("why", "")) if ok else "", "note": str(ans.get("note", ""))[:NOTE_CHARS] if ok else None, "usage": use}
        if not ok:
            out["bad"] = "the answer had no plan in it"
        return out

    def review(self, g, seat, history, old):
        rank = sorted(range(g.n), key=g.worth, reverse=True)
        prompt = (f"The game is over. You were seat {seat}. Results: " + ", ".join(f"seat {s} ${g.worth(s)}" for s in rank) + ".\n\n"
                  + "YOUR DECISIONS AND REASONS:\n" + history + "\n\nYOUR NOTEBOOK BEFORE THIS GAME:\n" + (old or "empty")
                  + f"\n\nRewrite your notebook for your next games, in at most {NOTEBOOK_WORDS} words: what works, what doesn't and why, and how sure you are. "
                    "One game proves little, so say when something is a guess. Drop what turned out wrong. Check every line against the rules and the map above, "
                    "and leave out anything they make impossible (a home, for one, is on the coast and touches at most 2 hexes).")
        ans, use = self.call(self.system(g), prompt, REVIEW, self.model, self.effort)
        text = ans.get("notebook") if isinstance(ans, dict) else None
        return (" ".join(text.split(" ")[:int(NOTEBOOK_WORDS * 1.5)]) if isinstance(text, str) else None), use


def make_seat(spec, seed, notebook=None, call=call_claude):
    """"greedy", "random", "human", or {"model": "haiku", "effort": "low", "goal": "...", "notebook": "name"}."""
    if spec == "greedy":
        return Bot(Greedy(seed))
    if spec == "random":
        return Bot(Random(seed))
    if spec == "human":
        return Human()
    return Claude(spec.get("model", "opus"), spec.get("effort", "medium"), spec.get("goal", ""), notebook, call)
