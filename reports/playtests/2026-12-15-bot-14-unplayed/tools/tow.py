#!/usr/bin/env python3
"""Bot run of 15 Dec 2026: tow a load along a list of points in short hops, watching the tow.

  tow.py SESSION LOG LOADNAME x,y[;x,y...] [hop_seconds] [time_speed]

After each hop prints what the screen says about the load (MOORED / TOWED / FREE) and stops the
moment the load is no longer TOWED, so the log shows where and when a tow came loose.
"""
import sys, math
import bot, play
session, log, name = sys.argv[1], sys.argv[2], sys.argv[3]
points = [[float(a) for a in p.split(",")] for p in sys.argv[4].split(";")]
hop = float(sys.argv[5]) if len(sys.argv) > 5 else 4.0
spd = float(sys.argv[6]) if len(sys.argv) > 6 else 1.0
S = lambda: bot.send(session, log, {"command": "state"})
def load(st):
    out = [str(o.get("object", "")) for o in st.get("objects", []) if name in str(o.get("object", ""))]
    txt = " | ".join(out)
    if not txt:
        import json
        j = json.dumps(st)
        i = j.find(name + " / ")
        txt = j[i:i + 60] if i >= 0 else "?"
    return txt
for goal in points:
    for n in range(40):
        st = S()
        if st.get("screen") != "mission":
            play.readout(st); sys.exit(0)
        me = [c for c in st["crafts"] if c.get("selected")][0]
        d = math.dist(me["pos"], goal)
        ld = load(st)
        print("T %.0f sub %s %s hull %s | %s" % (st["time"]["dive_seconds"], [round(v) for v in me["pos"]], me.get("band", ""), st.get("hull", ""), play.short(ld, 90)))
        if "TOWED" not in ld:
            print("TOW NOT HELD"); play.readout(st); sys.exit(0)
        if d < 35:
            break
        st = play.nav(session, log, goal, spd, hop, quiet=True, near=30)
play.readout(S())
