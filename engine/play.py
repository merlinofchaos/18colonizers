"""Play 18Colonizers in a browser against AI players. You see what a player at the table sees: the board, the market,
the companies, the public record and what players say. Never their reasoning, notes, prompts or advice.

  python3 engine/play.py new NAME [--seat 0] [--players 4] [--opponent opus] [--effort low] [--seed N]
                                  [--advice FILE] [--changes FILE]
  python3 engine/play.py NAME [--open] [--port 8120]      play it (again): the AIs act as their turns come

Your seat waits for you; every action you send is checked by the rules, and a refused one tells you why. The match is
saved after every decision, so stopping (Ctrl-C) and starting again goes on from where it was.
"""
import argparse
import json
import subprocess
import sys
import threading
import http.server
from pathlib import Path

import view
from match import Match
from replay import Replay, page
from seats import Human, Stop

HERE = Path(__file__).resolve().parent
PANEL = HERE / "play-panel.js"
SECRET = ("why", "note", "fallback", "tries", "prompt", "system", "out")   # what only a seat itself knows


def public(data):
    """The replay's data with everything private taken out."""
    data = dict(data)
    data["systems"], data["base"], data["goals"] = {}, "", [""] * len(data.get("goals", []))
    data["steps"] = [{k: v for k, v in s.items() if k not in SECRET} for s in data.get("steps", [])]
    return data


def refused(error):
    """Only why the last answer was refused: the runner keeps a list of every try."""
    last = error.strip().split("\n")[-1].strip()
    return last.split("}: ", 1)[1] if last.startswith("action ") and "}: " in last else last


class Box:
    """Between the match, in its thread, and the page: the question waiting for you, and your answer."""
    def __init__(self):
        self.cv = threading.Condition()
        self.ask, self.answer, self.stopped = None, None, False


class WebHuman(Human):
    def __init__(self, box, seat):
        self.box, self.seat = box, seat

    def plan(self, g, q, ctx):
        b = self.box
        with b.cv:
            b.ask = {"seat": q["seat"], "kind": q["kind"], "question": q, "text": view.ask(g, q), "table": view.table(g, q["seat"]),
                     "legal": g.legal(), "error": refused(ctx.get("error") or ""), "news": ctx.get("news") or []}
            b.answer = None
            b.cv.notify_all()
            while b.answer is None and not b.stopped:
                b.cv.wait(timeout=1)
            if b.stopped:
                raise Stop("the player left")
            a, b.ask, b.answer = b.answer, None, None
        return {"plan": a if isinstance(a, list) else [a]}


def run_match(m, box, state):
    try:
        state["out"] = m.run(budget=100000, dollars=1000)
    except Exception as e:   # shown on the page rather than lost in a thread
        state["out"] = f"stopped by an error: {e}"


def server(m, name, port, box, state, me):
    root = HERE / "matches" / name
    r, lock = Replay(root), threading.Lock()

    class Handler(http.server.BaseHTTPRequestHandler):
        def _send(self, body, kind):
            raw = body.encode()
            self.send_response(200)
            self.send_header("Content-Type", kind + "; charset=utf-8")
            self.send_header("Content-Length", str(len(raw)))
            self.send_header("Cache-Control", "no-store")
            self.end_headers()
            self.wfile.write(raw)

        def _local(self):
            host = (self.headers.get("Host") or "").rsplit(":", 1)[0]
            if host not in ("127.0.0.1", "localhost"):
                self.send_error(403)
                return False
            return True

        def do_GET(self):
            if not self._local():
                return
            path, _, query = self.path.partition("?")
            with lock:
                r.update()
                if path == "/":
                    html = page(public({**r.data(), "live": True}))
                    html = html.replace("</body>", f'<script>const ME={me};</script><script src="/panel.js"></script></body>', 1)
                    self._send(html, "text/html")
                elif path == "/new" and query.isdigit():
                    steps = [{k: v for k, v in s.items() if k not in SECRET} for s in r.steps[int(query):]]
                    self._send(json.dumps({"steps": steps, "status": r.status(), "problem": r.problem, "systems": {}}), "application/json")
                elif path == "/panel.js":
                    self._send(PANEL.read_text(), "text/javascript")
                elif path == "/me":
                    with box.cv:
                        ask = box.ask
                    q = m.g.question()
                    self._send(json.dumps({"ask": ask, "waiting": None if q is None or ask else {"seat": q["seat"], "kind": q["kind"]},
                                           "over": q is None, "out": state.get("out")}), "application/json")
                else:
                    self.send_error(404)

        def do_POST(self):
            if not self._local() or self.path != "/act":
                return
            n = int(self.headers.get("Content-Length") or 0)
            try:
                a = json.loads(self.rfile.read(n) or b"null")
            except ValueError:
                self.send_error(400)
                return
            with box.cv:
                if box.ask is None:
                    self._send(json.dumps({"ok": False, "error": "it isn't your turn"}), "application/json")
                    return
                box.answer = a
                box.cv.notify_all()
            self._send(json.dumps({"ok": True}), "application/json")

        def log_message(self, *a):
            pass

    return http.server.ThreadingHTTPServer(("127.0.0.1", port), Handler)


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("name", help='"new" to start a match, or the name of one to play')
    p.add_argument("rest", nargs="?")
    p.add_argument("--seat", type=int, default=0)
    p.add_argument("--players", type=int, default=4)
    p.add_argument("--opponent", default="opus", help="a model (opus, sonnet, haiku), or greedy or random bots for trying it out")
    p.add_argument("--effort", default="low")
    p.add_argument("--seed", type=int, default=1)
    p.add_argument("--advice", help="an advice file the AI players use instead of instructions.md (a league's, say)")
    p.add_argument("--changes", help="a JSON file of rule changes, as for match.py")
    p.add_argument("--open", action="store_true")
    p.add_argument("--port", type=int, default=8120)
    a = p.parse_args(argv)
    if a.name == "new":
        if not a.rest:
            sys.exit("new needs a name")
        ai = a.opponent if a.opponent in ("greedy", "random") else {"model": a.opponent, "effort": a.effort, **({"advice": str(Path(a.advice).resolve())} if a.advice else {})}
        seats = [("human" if k == a.seat else ai) for k in range(a.players)]
        Match.new(a.rest, seats, a.seed, changes=json.loads(Path(a.changes).read_text()) if a.changes else None)
        print(f"made {a.rest}: you are seat {a.seat}. Play it with: python3 engine/play.py {a.rest} --open")
        return
    m = Match(a.name)
    me = [k for k, s in enumerate(m.meta["seats"]) if s == "human"]
    if len(me) != 1:
        sys.exit("this match has no human seat (or more than one)")
    box, state = Box(), {}
    m.seats[me[0]] = WebHuman(box, me[0])
    s = server(m, a.name, a.port, box, state, me[0])
    threading.Thread(target=run_match, args=(m, box, state), daemon=True).start()
    url = f"http://127.0.0.1:{s.server_address[1]}/"
    print(f"{a.name}: you are seat {me[0]}. Playing at {url} (Ctrl-C to stop; it goes on from here next time)", flush=True)
    if a.open:
        subprocess.run(["open", url], check=False)
    try:
        s.serve_forever()
    except KeyboardInterrupt:
        with box.cv:
            box.stopped = True
            box.cv.notify_all()


if __name__ == "__main__":
    main()
