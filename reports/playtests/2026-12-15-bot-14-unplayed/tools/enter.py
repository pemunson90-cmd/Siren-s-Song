#!/usr/bin/env python3
"""Bot run of 15 Dec 2026: put a fresh player profile at the start of one mission.

  enter.py SESSION LOG OPERATION_NUMBER THREAD CHANNEL VOTE SORLEY

A fresh profile cannot reach a late mission without playing the whole campaign, so this
uses two shortcuts, both logged: it opens every mission on the list, and it sets the story
history the mission expects through the developer console (thread deep or shelf, Confluence
channel concealed or overt, late vote, Sorley found or absent). The dive is then started by
the game's own start order (briefing, ENTER WATER). The developer mark the console leaves is
cleared right after, so steering, air, damage and the result screen follow normal player rules.
Equipment is the stock fit of a new profile.
"""
import sys, time, json
import bot, play

session, log, number = sys.argv[1], sys.argv[2], int(sys.argv[3])
preset = " ".join(sys.argv[4:8])
bot.launch(session)
time.sleep(5)
def step(req, show=True):
    r = bot.send(session, log, req)
    if show:
        print(play.short({k: v for k, v in r.items() if k not in ("id", "command", "state")}, 400))
    return r
step({"command": "state"}, False)
step({"command": "eval", "expr": 'game.set("unlocked",41)'})
step({"command": "debug", "line": "preset " + preset})
r = step({"command": "order", "order": "start", "operation": number})
step({"command": "eval", "expr": 'game.sim.mission.erase("dev")'})
step({"command": "eval", "expr": 'game.set_meta("dev_profile",false)'})
step({"command": "eval", "expr": '[game.sim.mission.id, game.sim.mission.get("dev",false), game.get_meta("dev_profile",false)]'})
b = bot.send(session, log, {"command": "eval", "expr": "game.sim.mission.brief"})
print("BRIEF:", b.get("value", b))
play.readout(bot.send(session, log, {"command": "state"}))
