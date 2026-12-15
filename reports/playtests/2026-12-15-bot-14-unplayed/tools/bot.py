#!/usr/bin/env python3
"""Bot run of 15 Dec 2026: a small Linux client for the game's own no-screen play commands.

It starts the game with no window, sends one request at a time through the same
request/result files the critic kit uses, and writes every request and every full
reply to a log file. It changes nothing in the game.

Usage:
  bot.py launch SESSION            start a fresh player profile and game
  bot.py quit SESSION
  bot.py send SESSION LOG '<json>' one request; full reply appended to logs/LOG.jsonl
"""
import json, os, pathlib, subprocess, sys, time

HERE = pathlib.Path(__file__).resolve().parent
REPORT = HERE.parent
REPO = REPORT.parents[2]
GAME = REPO / "game"
LOGS = REPORT / "logs"
RUNTIME = pathlib.Path(os.environ.get("BOT_RUNTIME", "/home/claude/botrun"))
GODOT = os.environ.get("GODOT_BIN", str(pathlib.Path.home() / ".cache/sirens-song-toolchain/bin/godot"))


def paths(session):
    base = RUNTIME / session
    return base, base / "control", base / "home"


def launch(session):
    base, control, home = paths(session)
    control.mkdir(parents=True, exist_ok=True)
    home.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ)
    env.update({
        "PLAYKIT_CONTROL": str(control),
        "PLAYKIT_SIZE": "2184x1968",
        "HOME": str(home),
        "XDG_DATA_HOME": str(home / ".local/share"),
        "XDG_CONFIG_HOME": str(home / ".config"),
        "XDG_CACHE_HOME": str(home / ".cache"),
    })
    out = open(base / "godot.log", "ab")
    proc = subprocess.Popen(
        [GODOT, "--headless", "--path", str(GAME), "--script", str(HERE / "bot_driver.gd")],
        env=env, stdout=out, stderr=subprocess.STDOUT, start_new_session=True)
    (base / "pid").write_text(str(proc.pid))
    (base / "counter").write_text("0")
    return proc.pid


def send(session, log, request, timeout=600):
    base, control, _ = paths(session)
    counter = base / "counter"
    n = int(counter.read_text()) + 1
    counter.write_text(str(n))
    rid = "%06d" % n
    tmp = control / ("pending-%s.tmp" % rid)
    tmp.write_text(json.dumps(request))
    tmp.rename(control / ("request-%s.json" % rid))
    result_path = control / ("result-%s.json" % rid)
    start = time.time()
    while not result_path.exists():
        if time.time() - start > timeout:
            result = {"ok": False, "error": "client timeout after %ss" % timeout}
            break
        time.sleep(0.05)
    else:
        result = json.loads(result_path.read_text())
    LOGS.mkdir(exist_ok=True)
    with open(LOGS / (log + ".jsonl"), "a") as f:
        f.write(json.dumps({"at_utc": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
                            "real_seconds": round(time.time() - start, 2),
                            "request": request, "result": result}) + "\n")
    return result


def quit_game(session):
    base, _, _ = paths(session)
    try:
        send(session, "_session", {"command": "quit"}, timeout=20)
    except Exception:
        pass
    pid = base / "pid"
    if pid.exists():
        try:
            os.kill(int(pid.read_text()), 15)
        except ProcessLookupError:
            pass


if __name__ == "__main__":
    cmd = sys.argv[1]
    if cmd == "launch":
        print(launch(sys.argv[2]))
    elif cmd == "quit":
        quit_game(sys.argv[2])
    elif cmd == "send":
        print(json.dumps(send(sys.argv[2], sys.argv[3], json.loads(sys.argv[4])), indent=1))
