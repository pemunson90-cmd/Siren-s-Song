#!/usr/bin/env python3
"""Bot run of 15 Dec 2026: place every unmarked job site of a mission.

  locate.py SESSION LOG

The Iron Choir missions put no job marker on the chart. Each greyed job button on the order
wheel says how far away its site is, so the bot reads those distances from three spots near
the start and works out where each site must be. It prints the places; it presses nothing.
"""
import sys, re, math
import bot, play
session, log = sys.argv[1], sys.argv[2]
def read():
    st = bot.send(session, log, {"command": "state"})
    pos = [c for c in st["crafts"] if c.get("selected")][0]["pos"]
    out = {}
    for pg in st.get("controls", []):
        if pg["page"] in ("craft", "route", "acoustics", "tools"):
            continue
        for c in pg["controls"]:
            m = re.search(r"(\d+)\s*m away", c.get("reason", ""))
            if m:
                out[c["label"]] = int(m.group(1))
    return st, pos, out
st, p0, r0 = read()
reads = [(p0, r0)]
for dx, dy in ((140, 0), (0, -140), (0, 140), (-140, 0)):
    if len(reads) >= 3:
        break
    st2 = play.nav(session, log, [p0[0] + dx, p0[1] + dy], 1, 14, quiet=True, near=15)
    if st2.get("screen") != "mission":
        play.readout(st2); sys.exit(0)
    st2, p, r = read()
    if all(math.dist(p, q) > 80 for q, _ in reads):
        reads.append((p, r))
w, h = st.get("chart", {}).get("world_m", [3000, 3000])
print("read from", [[round(a) for a in p] for p, _ in reads])
for label in r0:
    pts = [(p, r[label]) for p, r in reads if label in r]
    best = min(((sum((math.dist((x, y), p) - d) ** 2 for p, d in pts), x, y) for x in range(0, int(w) + 1, 10) for y in range(0, int(h) + 1, 10)))
    print("SITE %-22s near %s (fit error %.0f, readings %s)" % (label, [best[1], best[2]], math.sqrt(best[0]), [d for _, d in pts]))
play.readout(bot.send(session, log, {"command": "state"}))
