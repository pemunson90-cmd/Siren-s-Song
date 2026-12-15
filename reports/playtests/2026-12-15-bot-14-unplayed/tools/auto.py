#!/usr/bin/env python3
"""Bot run of 15 Dec 2026: a simple first-time player for one mission.

  auto.py SESSION LOG

Plan: for each required objective, sail to its search area, find it, do the camera job
(changing depth band when the camera says which band it needs), then sail to the recovery
point and settle in the band the game asks for. It stops and prints the screen whenever a
card, a Siren lock or anything it does not understand comes up, so the pilot can decide.
"""
import sys, re, math
import bot, play

session, log = sys.argv[1], sys.argv[2]
S = lambda: bot.send(session, log, {"command": "state"})
O = lambda **k: bot.send(session, log, dict(k, command="order"))
def run(sec, speed=1):
    r = bot.send(session, log, {"command": "run", "seconds": sec, "speed": speed})
    for m in r.get("messages", []):
        print("   MSG", play.short(m, 220))
    return r
def band(name):
    r = O(order="depth", band=name.lower())
    msg = str(r.get("message", "")) + " " + str(r.get("refusal", ""))
    if "SEND ANYWAY" in msg:
        r = O(order="answer", button="SEND ANYWAY"); msg += " -> " + str(r.get("message", ""))
    print("BAND", name, "->", play.short(msg, 160))
    if r.get("ok"):
        run(5)
    return r.get("ok")
def me(st):
    return [c for c in st["crafts"] if c.get("selected")][0]
def stuck(why, st=None):
    print("AUTO STOPS:", why); play.readout(st or S()); sys.exit(0)

st = S()
if st.get("screen") != "mission":
    play.readout(st); sys.exit(0)
for ob in [o for o in st["objectives"] if not o.get("optional")]:
    i = ob["index"]
    cur = lambda s: [o for o in s["objectives"] if o["index"] == i][0]
    if cur(st)["status"] == "FILED":
        continue
    print("== objective", i, ob["label"])
    if cur(st)["status"] == "SEARCH AREA":
        st = play.nav(session, log, ob["pos"], 4, 200, until=lambda s: cur(s)["status"] != "SEARCH AREA", quiet=True)
        if st.get("screen") != "mission" or st.get("outcome"):
            stuck("the dive ended on the way", st)
        if st.get("prompts"):
            stuck("a card is open", st)
        if cur(st)["status"] == "SEARCH AREA":
            # not found from this band at the centre of the area: try the other bands on the spot
            for b in ("deep", "middle", "shallow"):
                if me(st)["depth"].lower() != b and band(b):
                    st = S()
                    if cur(st)["status"] != "SEARCH AREA":
                        break
            if cur(st)["status"] == "SEARCH AREA":
                stuck("searched the dashed area and did not find it", st)
    for attempt in range(6):
        st = S()
        if st.get("prompts") or st.get("locks"):
            tips = [p for p in st["prompts"] if p.get("kind") == "tip"]
            if tips and not st.get("locks"):
                O(order="answer", button="GOT IT"); continue
            if play.handle_lock(session, log, st):
                run(3); continue
            stuck("a card or lock is open", st)
        if cur(st)["status"] == "FILED":
            break
        cam = st.get("camera", {}).get("text", "")
        print("   CAMERA:", play.short(cam, 260))
        m = re.search(r"seen only from (SHALLOW|MIDDLE|DEEP)", cam) or re.search(r"need[s]? (SHALLOW|MIDDLE|DEEP)", cam)
        if m and me(st)["depth"] != m.group(1):
            if not band(m.group(1)):
                stuck("could not change to the band the camera asks for", None)
            continue
        d = math.dist(me(st)["pos"], cur(st)["pos"])
        if d > 200:
            p0, p1 = me(st)["pos"], cur(st)["pos"]
            goal = [p1[0] + (p0[0] - p1[0]) / d * 140, p1[1] + (p0[1] - p1[1]) / d * 140]
            st = play.nav(session, log, goal, 2, 60, quiet=True); continue
        r = O(order="operate")
        print("   WORK ->", r.get("ok"), play.short(str(r.get("message", "")) + " | " + str(r.get("refusal", "")), 260))
        if not r.get("ok"):
            stuck("the camera or work button refused")
        sec = re.search(r"(\d+(?:\.\d+)?)\s*s", str(r.get("message", "")))
        rr = run((float(sec.group(1)) if sec else 6) + 2)
        if rr.get("stopped") not in ("time_elapsed", None):
            stuck("stopped during the job: %s" % rr.get("stopped"))
    else:
        stuck("job not filed after several tries")
st = S()
print("== return")
for attempt in range(8):
    st = S()
    if st.get("screen") != "mission" or st.get("outcome"):
        break
    ex = st["extraction"]
    if st.get("prompts") or st.get("locks"):
        if play.handle_lock(session, log, st):
            run(3); continue
        stuck("a card or lock is open", st)
    cors = [c for c in ex.get("corridors", []) if c.get("available")] or ex.get("corridors", [])
    goal = min(cors, key=lambda c: math.dist(c["pos"], me(st)["pos"]))["pos"]
    if math.dist(me(st)["pos"], goal) > 45:
        st = play.nav(session, log, goal, 4, 240, quiet=True, near=25)
        if st.get("screen") != "mission":
            break
        if math.dist(me(st)["pos"], goal) > 45:
            stuck("did not reach the recovery point", st)
        continue
    hint = str(ex.get("hint", "")) + " " + str(ex.get("leave_blocked_reason", ""))
    m = re.search(r"must be in (SHALLOW|MIDDLE|DEEP)", hint)
    if m and me(st)["depth"] != m.group(1):
        band(m.group(1)); continue
    r = run(6)
    if r.get("state", {}).get("screen") != "mission":
        break
    if attempt >= 3:
        stuck("at the recovery point but the dive does not end", r.get("state"))
play.readout(S())
