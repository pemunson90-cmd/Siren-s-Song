#!/usr/bin/env python3
"""Bot run of 15 Dec 2026: one bot turn = some orders, then let the dive run, then a short readout.

  play.py SESSION LOG [step ...]

Steps, in order:
  o:<json>        an order, for example o:{"order":"depth","band":"deep"}
  go:x,y[;x,y]    route the selected craft (replace) through these chart points
  goa:x,y[;x,y]   same, appended to the route
  c:<label>       press an order wheel button by label
  a:<label>       answer an open card or prompt by button label
  r:<seconds>[@speed]   run the dive (speed 1, 2 or 4)
  ri:<seconds>[@speed]  run and insist through an open lock card
  s               print the readout only
  S               print the whole state
The full reply to every request goes to logs/LOG.jsonl through bot.py.
"""
import json, sys
import bot


def short(v, n=160):
    t = v if isinstance(v, str) else json.dumps(v)
    return t if len(t) <= n else t[:n] + "..."


def readout(st):
    if st.get("screen") != "mission":
        print("SCREEN", st.get("screen"), "|", short(st.get("text", ""), 600))
        for p in st.get("prompts", []):
            print("  PROMPT", p.get("kind"), short(p.get("text", ""), 500), "|", [b["label"] for b in p.get("buttons", []) if b.get("enabled", True)])
        return
    t = st.get("time", {}); ox = st.get("oxygen", {})
    print("T %.1fs %s | air %s%% %ss | hull %s | %s | outcome=%r" % (
        t.get("dive_seconds", 0), t.get("state"), ox.get("percent"), ox.get("seconds_left"), st.get("hull"),
        st.get("hunt", {}).get("label", ""), st.get("outcome")))
    for c in st.get("crafts", []):
        if c.get("aboard") and not c.get("launched"):
            continue
        print("  %s%s pos=%s %s spd=%s task=%s hold=%s silent=%s route=%s %s" % (
            "*" if c.get("selected") else " ", c["name"], [round(x) for x in c["pos"]], c.get("depth"), c.get("speed"),
            c.get("task"), c.get("hold"), c.get("silent"), short(c.get("route", []), 120),
            ("bat=%s" % c.get("battery")) if "battery" in c else ""))
    for k in st.get("contacts", []):
        print("  CONTACT", short(k, 220))
    for o in st.get("objectives", []):
        print("  OBJ %s %s%s pos=%s r=%s %s" % (o.get("index"), o.get("label"), " (opt)" if o.get("optional") else "",
              [round(x) for x in o.get("pos", [])], o.get("search_radius"), o.get("status")))
    e = st.get("extraction", {})
    print("  EXIT may_leave=%s records=%s blocked=%r hint=%r %s" % (e.get("quietus_may_leave_now"), e.get("records_complete"),
          e.get("leave_blocked_reason"), e.get("hint"), [(c["name"], c["pos"], c["available"]) for c in e.get("corridors", [])]))
    for l in st.get("locks", []):
        print("  LOCK", short(l, 300))
    for p in st.get("prompts", []):
        print("  PROMPT", p.get("kind"), short(p.get("text", ""), 500), "|", [b["label"] for b in p.get("buttons", [])], short({k: v for k, v in p.items() if k not in ("kind", "text", "buttons")}, 200))
    print("  STATUS", st.get("status_line"))
    for s in st.get("strip", []):
        print("  STRIP", short(s, 300))
    ch = st.get("chart", {})
    print("  CHART %s %s rock=%s cam=%s" % (ch.get("kind"), ch.get("band"), len(ch.get("rock_cells", ch.get("rock", []))), short(st.get("camera", {}).get("text", ""), 200)))


def pts(text):
    return [[float(a) for a in p.split(",")] for p in text.split(";")]


def main():
    session, log = sys.argv[1], sys.argv[2]
    for step in sys.argv[3:]:
        kind, _, arg = step.partition(":")
        if kind in ("o", "go", "goa", "c", "a"):
            if kind == "o":
                req = json.loads(arg)
            elif kind in ("go", "goa"):
                req = {"order": "route", "points": pts(arg), "mode": "replace" if kind == "go" else "append"}
            elif kind == "c":
                req = {"order": "control", "label": arg}
            else:
                req = {"order": "answer", "button": arg}
            req["command"] = "order"
            r = bot.send(session, log, req)
            print("ORDER %s -> ok=%s %s" % (short({k: v for k, v in req.items() if k != "command"}, 200), r.get("ok"),
                  short({k: v for k, v in r.items() if k not in ("ok", "id", "command", "order", "state")}, 500)))
        elif kind in ("r", "ri"):
            sec, _, spd = arg.partition("@")
            req = {"command": "run", "seconds": float(sec)}
            if spd:
                req["speed"] = float(spd)
            if kind == "ri":
                req["insist"] = True
            r = bot.send(session, log, req)
            print("RUN %s -> ok=%s stopped=%r rate=%s %s" % (arg, r.get("ok"), r.get("stopped"), r.get("game_seconds_per_real_second"),
                  short({k: v for k, v in r.items() if k in ("error", "refusal", "speed_note")}, 300)))
            for ev in r.get("events", []):
                print("   EVENT", short(ev, 260))
            for m in r.get("messages", []):
                print("   MSG", short(m, 260))
            if isinstance(r.get("state"), dict):
                readout(r["state"])
        elif kind == "s":
            readout(bot.send(session, log, {"command": "state"}))
        elif kind == "S":
            print(json.dumps(bot.send(session, log, {"command": "state"}), indent=1))


if __name__ == "__main__":
    main()
