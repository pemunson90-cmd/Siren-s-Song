#!/usr/bin/env python3
"""Bot run of 15 Dec 2026: fetch the material a recovery mouth asks for.

  mat.py SESSION LOG [x,y]

The material has no chart mark. The greyed RECOVER MATERIAL button says how far away it is,
so the bot compares that distance with every place the chart does mark and sails to the one
that fits (or to x,y if given), then presses RECOVER MATERIAL and waits out the winch.
"""
import sys, re, math
import bot, play
session, log = sys.argv[1], sys.argv[2]
LABEL = "RECOVER MATERIAL"
S = lambda: bot.send(session, log, {"command": "state"})
def button(st):
    for pg in st.get("controls", []):
        for c in pg["controls"]:
            if c["label"].startswith("RECOVER MATERIAL") or c["label"].startswith("WINCH MATERIAL"):
                m = re.search(r"(\d+)\s*m away", c.get("reason", ""))
                global LABEL
                LABEL = c["label"]
                return c["enabled"], (int(m.group(1)) if m else None), c.get("reason", "")
    return None, None, "no RECOVER MATERIAL button on the wheel"
st = S(); me = [c for c in st["crafts"] if c.get("selected")][0]
en, d, why = button(st); print("button:", en, d, why)
if len(sys.argv) > 3:
    goal = [float(a) for a in sys.argv[3].split(",")]
elif not en and d is not None:
    # three distance readings from three spots fix the place
    reads = [(me["pos"], d)]
    for dx, dy in ((130, 0), (0, 130), (-130, 0), (0, -130)):
        if len(reads) >= 3:
            break
        st2 = play.nav(session, log, [me["pos"][0] + dx, me["pos"][1] + dy], 1, 12, quiet=True, near=15)
        if st2.get("screen") != "mission":
            play.readout(st2); sys.exit(0)
        p2 = [c for c in st2["crafts"] if c.get("selected")][0]["pos"]
        e2, d2, w2 = button(st2)
        if d2 is not None and math.dist(p2, reads[-1][0]) > 60:
            reads.append((p2, d2))
    w, h = st.get("chart", {}).get("world_m", [3000, 3000])
    best = min(((sum((math.dist((x, y), p) - r) ** 2 for p, r in reads), x, y) for x in range(0, int(w) + 1, 10) for y in range(0, int(h) + 1, 10)))
    goal = [best[1], best[2]]
    print("readings:", [([round(a) for a in p], r) for p, r in reads], "-> material near", goal)
elif not en:
    print("cannot place the material from here:", why); play.readout(st); sys.exit(0)
if not en:
    for near in (55, 30, 12):
        st = play.nav(session, log, goal, 4 if near == 55 else 1, 120, quiet=True, near=near)
        if st.get("screen") != "mission":
            play.readout(st); sys.exit(0)
        en, d, why = button(st); print("button:", en, d, why)
        if en:
            break
if en:
    r = bot.send(session, log, {"command": "order", "order": "control", "label": LABEL})
    print("RECOVER ->", r.get("ok"), r.get("message"), r.get("refusal"))
    rr = bot.send(session, log, {"command": "run", "seconds": 7, "speed": 1})
    print(rr.get("stopped"), [m["text"] for m in rr.get("messages", [])])
play.readout(S())
