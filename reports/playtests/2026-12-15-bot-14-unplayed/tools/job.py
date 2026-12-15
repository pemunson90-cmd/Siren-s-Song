#!/usr/bin/env python3
"""Bot run of 15 Dec 2026: do one order-wheel job at a place.

  job.py SESSION LOG "BUTTON LABEL" x,y [extra_wait_seconds]

Sails the selected craft toward x,y until the button stops being greyed out (changing band or
settling if the button says so), presses it, and lets the job's own time run.
"""
import sys, re, math
import bot, play
session, log, label = sys.argv[1], sys.argv[2], sys.argv[3]
goal = [float(a) for a in sys.argv[4].split(",")]
extra = float(sys.argv[5]) if len(sys.argv) > 5 else 2.0
S = lambda: bot.send(session, log, {"command": "state"})
def button(st):
    for pg in st.get("controls", []):
        for c in pg["controls"]:
            if c["label"].replace("\n", " ").startswith(label):
                return c["enabled"], c.get("reason", "")
    return None, "no such button on the wheel now"
def run(sec):
    r = bot.send(session, log, {"command": "run", "seconds": sec, "speed": 1})
    for m in r.get("messages", []):
        print("   MSG", play.short(m, 230))
    return r
st = S()
for step in range(12):
    if st.get("screen") != "mission":
        play.readout(st); sys.exit(0)
    en, why = button(st)
    if en:
        break
    print("button:", en, why)
    m = re.search(r"Needs (SHALLOW|MIDDLE|DEEP)", why)
    if m:
        r = bot.send(session, log, {"command": "order", "order": "depth", "band": m.group(1).lower()})
        if "SEND ANYWAY" in str(r.get("message", "")) + str(r.get("refusal", "")):
            bot.send(session, log, {"command": "order", "order": "answer", "button": "SEND ANYWAY"})
        run(5); st = S(); continue
    if "Settle" in why:
        run(2); st = S(); continue
    me = [c for c in st["crafts"] if c.get("selected")][0]
    d = math.dist(me["pos"], goal)
    near = 55 if d > 70 else 30 if d > 40 else 10
    if any(p.get("kind") != "tip" for p in st.get("prompts", [])) and not any(p.get("kind") == "lock" for p in st.get("prompts", [])):
        print("a card is open"); play.readout(st); sys.exit(0)
    st = play.nav(session, log, goal, 4 if d > 300 else 1, 150, quiet=True, near=near)
else:
    print("could not get the button to light"); play.readout(st); sys.exit(0)
r = bot.send(session, log, {"command": "order", "order": "control", "label": label})
msg = str(r.get("message", "")) + " " + str(r.get("refusal", ""))
print("PRESS", label, "->", r.get("ok"), play.short(msg, 260))
sec = re.search(r"(\d+(?:\.\d+)?)\s*s\b", msg)
if r.get("ok"):
    rr = run((float(sec.group(1)) if sec else 6) + extra)
    print("   stopped:", rr.get("stopped"))
play.readout(S())
