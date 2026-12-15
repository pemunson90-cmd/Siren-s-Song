#!/usr/bin/env python3
"""Bot run of 15 Dec 2026: sail a list of points until a new chart objective or a named line shows.

  seek.py SESSION LOG WORD x,y[;x,y...]

Stops as soon as an objective whose name holds WORD is on the chart, or the strip stops saying
"Use Survey or listen elsewhere", and prints what the screen then says.
"""
import sys, json
import bot, play
session, log, word = sys.argv[1], sys.argv[2], sys.argv[3]
points = [[float(a) for a in p.split(",")] for p in sys.argv[4].split(";")]
def hit(st):
    return any(word in str(o.get("label", "")) for o in st.get("objectives", [])) or word + " located" in json.dumps(st.get("messages", ""))
for goal in points:
    st = play.nav(session, log, goal, 1, 60, until=hit, quiet=False)
    if st.get("screen") != "mission" or hit(st):
        break
play.readout(st)
