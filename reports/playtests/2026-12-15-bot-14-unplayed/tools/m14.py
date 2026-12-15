#!/usr/bin/env python3
"""Bot run of 15 Dec 2026: helpers for mission 14 by the sheltered course.

  m14.py SESSION LOG STEP...   steps: t (transmit at the sector), a (record the reply),
  g:x,y (open the service gate near x,y), c (choose SHELTERED), w:SEC (wait), r (readout)
Prints the greyed-out gate and recipient button text after every step.
"""
import sys, json, re, math
import bot, play
s, l = sys.argv[1], sys.argv[2]
S = lambda: bot.send(s, l, {"command": "state"})
def run(sec):
    r = bot.send(s, l, {"command": "run", "seconds": sec, "speed": 1})
    for m in r.get("messages", []): print("   MSG", m)
    if r.get("stopped") not in ("time_elapsed",): print("   stopped:", r.get("stopped"))
    return r
def btn(st, word):
    out = []
    for o in st.get("object_controls", []) if isinstance(st.get("object_controls"), list) else []:
        pass
    j = json.dumps(st)
    for m in re.finditer(r'\{"enabled": (true|false), "label": "(%s[^"]*)"(?:, "reason": "([^"]*)")?\}' % word, j):
        out.append((m.group(2), m.group(1), m.group(3) or ""))
    return out
def show(st=None):
    st = st or S()
    me = [c for c in st["crafts"] if c.get("selected")][0]
    print("T %.0f at %s hull %s air %s | GATE %s | COURSE %s %s" % (st["time"]["dive_seconds"], [round(v) for v in me["pos"]], st.get("hull"), st.get("oxygen", {}).get("seconds_left"), btn(st, "OPEN SERVICE"), btn(st, "SHELTERED"), btn(st, "EXPOSED")))
    return st
def job(tag, wait, tries=5):
    for k in range(tries):
        r = bot.send(s, l, {"command": "order", "order": "operate"})
        print(tag, r.get("ok"), r.get("message", "")[:110], r.get("refusal", "")[:110])
        if r.get("ok"):
            run(wait); return True
        run(2)
    return False
def press(label, obj, wait):
    r = bot.send(s, l, {"command": "order", "order": "control", "label": label, "object": obj})
    print("PRESS", label, r.get("ok"), r.get("message", "")[:160], r.get("refusal", "")[:160])
    if r.get("ok"): run(wait)
    return r.get("ok")
show()
for step in sys.argv[3:]:
    if step == "t":
        play.nav(s, l, [500, 1264], 1, 90, quiet=True); job("TRANSMIT", 7)
    elif step == "a":
        play.nav(s, l, [1773, 479], 1, 120, quiet=True); job("LISTEN", 5)
    elif step.startswith("n:"):
        play.nav(s, l, [float(v) for v in step[2:].split(",")], 1, 120, quiet=True)
    elif step.startswith("g:"):
        goal = [float(v) for v in step[2:].split(",")]
        for k in range(8):
            st = S(); b = btn(st, "OPEN SERVICE")
            if b and b[0][1] == "true": break
            me = [c for c in st["crafts"] if c.get("selected")][0]
            d = math.dist(me["pos"], goal)
            play.nav(s, l, goal, 1, 60, quiet=True, near=45 if d > 60 else 15)
            if "Settle" in str(b): run(2)
        show(); b = btn(S(), "OPEN SERVICE")
        if b: press(b[0][0], "SERVICE GATE", 7)
    elif step == "c":
        press("SHELTERED SERVICE COURSE", "WARNING RECIPIENT", 2)
    elif step.startswith("w:"):
        run(float(step[2:]))
    st = show()
    if st.get("screen") != "mission":
        play.readout(st); break
