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
  nav:x,y[@speed[/maxsec]]  sail the selected craft there, replotting round rock as it is charted
  b:<band>        change depth band (shallow, middle, deep), sending anyway into uncharted water, and wait out the change
  s               print the readout only
  L               print the job buttons on the order wheel and on charted objects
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
    print("  OBJ " + " ; ".join("%s:%s%s@%s %s" % (o.get("index"), o.get("label"), "(opt)" if o.get("optional") else "",
          [round(x) for x in o.get("pos", [])], o.get("status")) for o in st.get("objectives", [])))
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


def _blocked(chart):
    cell = chart.get("cell_m", 40.0)
    if chart.get("kind") == "earned":
        return {(int(c[0]), int(c[1])) for c in chart.get("rock_cells", [])}, cell
    # opening chart: briefed rock polygons; mark every cell whose centre is inside one
    out = set()
    w, h = chart.get("world_m", [3000, 2000])
    polys = chart.get("rock", [])
    for cx in range(int(w // cell) + 1):
        for cy in range(int(h // cell) + 1):
            x, y = (cx + .5) * cell, (cy + .5) * cell
            for poly in polys:
                pts_ = poly.get("points", poly) if isinstance(poly, dict) else poly
                inside = False
                n = len(pts_)
                for i in range(n):
                    x1, y1 = pts_[i][0], pts_[i][1]; x2, y2 = pts_[(i + 1) % n][0], pts_[(i + 1) % n][1]
                    if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1:
                        inside = not inside
                if inside:
                    out.add((cx, cy)); break
    return out, cell


def _clear(a, b, blocked, cell, margin=18.0):
    import math
    d = math.dist(a, b); n = max(1, int(d / 8))
    for i in range(n + 1):
        x = a[0] + (b[0] - a[0]) * i / n; y = a[1] + (b[1] - a[1]) * i / n
        for dx in (-margin, 0, margin):
            for dy in (-margin, 0, margin):
                if (int((x + dx) // cell), int((y + dy) // cell)) in blocked:
                    return False
    return True


def plan(start, goal, chart, extra=()):
    """Shortest way round the rock the chart shows now. Unknown water counts as open, as it does for a player."""
    import heapq, math
    blocked, cell = _blocked(chart)
    blocked |= set(extra)
    w, h = chart.get("world_m", [3000, 2000])
    if _clear(start, goal, blocked, cell):
        return [goal]
    sc = (int(start[0] // cell), int(start[1] // cell)); gc = (int(goal[0] // cell), int(goal[1] // cell))
    fat = set()
    for (bx, by) in blocked:
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                fat.add((bx + dx, by + dy))
    fat.discard(sc); fat.discard(gc)
    for use in (fat, blocked):
        openq = [(0, sc)]; came = {}; cost = {sc: 0}
        while openq:
            _, cur = heapq.heappop(openq)
            if cur == gc:
                break
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    if not dx and not dy:
                        continue
                    nx = (cur[0] + dx, cur[1] + dy)
                    if nx[0] < 0 or nx[1] < 0 or nx[0] > w // cell or nx[1] > h // cell or nx in use:
                        continue
                    if dx and dy and ((cur[0] + dx, cur[1]) in use or (cur[0], cur[1] + dy) in use):
                        continue
                    c = cost[cur] + math.hypot(dx, dy)
                    if c < cost.get(nx, 1e18):
                        cost[nx] = c; came[nx] = cur
                        heapq.heappush(openq, (c + math.dist(nx, gc), nx))
        if gc in came or gc == sc:
            break
    else:
        return [goal]
    cells = [gc]
    while cells[-1] in came:
        cells.append(came[cells[-1]])
    cells.reverse()
    pts_ = [list(start)] + [[(c[0] + .5) * cell, (c[1] + .5) * cell] for c in cells[1:-1]] + [list(goal)]
    out = []; i = 0
    while i < len(pts_) - 1:
        j = len(pts_) - 1
        while j > i + 1 and not _clear(pts_[i], pts_[j], blocked, cell):
            j -= 1
        out.append(pts_[j]); i = j
    return out


def handle_lock(session, log, st):
    """A Siren lock card: use an EMP if one is left, else a decoy on the marked point. Returns True if answered."""
    for p in st.get("prompts", []):
        if p.get("kind") != "lock":
            continue
        labels = [b["label"] for b in p.get("buttons", []) if b.get("enabled", True)]
        print("   LOCK CARD:", short(p.get("text", ""), 230), "|", labels)
        emp = [l for l in labels if l.startswith("EMP")]
        dec = [l for l in labels if l.startswith("DECOY")]
        if emp:
            r = bot.send(session, log, {"command": "order", "order": "answer", "button": "EMP"})
            print("   bot answers EMP ->", r.get("ok"), short(r.get("message", r.get("refusal", "")), 160)); return bool(r.get("ok"))
        if dec:
            r = bot.send(session, log, {"command": "order", "order": "answer", "button": "DECOY"})
            r2 = bot.send(session, log, {"command": "order", "order": "tool", "tool": "decoy"})
            print("   bot answers DECOY ->", r.get("ok"), r2.get("ok"), short(r2.get("message", r2.get("refusal", "")), 160)); return bool(r2.get("ok"))
        print("   no tool left for this lock"); return False
    return False


def nav(session, log, goal, speed=4.0, max_seconds=240.0, craft=None, bands=True, until=None, near=30.0, quiet=False):
    """Sail the selected craft to a point, replotting round rock as the chart reveals it. Stops for anything else."""
    import math
    spent = 0.0; r = None; extra = set()
    for attempt in range(60):
        st = bot.send(session, log, {"command": "state"})
        me = [c for c in st.get("crafts", []) if c.get("selected")]
        if st.get("screen") != "mission" or not me or st.get("outcome"):
            break
        me = me[0]
        if until is not None and until(st):
            print("NAV stopped: found what it was looking for at", [round(x) for x in me["pos"]], "after", round(spent), "s"); return st
        if math.dist(me["pos"], goal) < near:
            print("NAV arrived at", [round(x) for x in me["pos"]], "after", round(spent), "s")
            if not quiet:
                readout(st)
            return st
        if spent >= max_seconds:
            print("NAV out of time budget"); break
        tips = [p for p in st.get("prompts", []) if p.get("kind") == "tip"]
        if tips and len(tips) == len(st.get("prompts", [])) and not st.get("locks"):
            print("   TIP closed:", short(tips[0].get("text", ""), 200))
            bot.send(session, log, {"command": "order", "order": "answer", "button": "GOT IT"}); continue
        if any(p.get("kind") == "lock" for p in st.get("prompts", [])):
            if handle_lock(session, log, st):
                continue
            print("NAV stopped: lock card not answered"); break
        if st.get("prompts"):
            print("NAV stopped: a card is open"); break
        path = plan(me["pos"], goal, st.get("chart", {}), extra)
        o = bot.send(session, log, {"command": "order", "order": "route", "points": path, "mode": "replace"})
        if not o.get("ok"):
            print("NAV route refused:", short(o, 300)); break
        if o.get("warning"):
            a = bot.send(session, log, {"command": "order", "order": "answer", "button": "SEND ANYWAY"})
        st2 = bot.send(session, log, {"command": "state"})
        me2 = [c for c in st2.get("crafts", []) if c.get("selected")][0]
        if me2.get("hold"):
            bot.send(session, log, {"command": "order", "order": "hold", "on": False})
        chunk = min(3.0, max_seconds - spent)
        r = bot.send(session, log, {"command": "run", "seconds": chunk, "speed": speed})
        t = r.get("state", {}).get("time", {}).get("dive_seconds", 0) - st.get("time", {}).get("dive_seconds", 0)
        spent += max(t, 0.1)
        for ev in r.get("events", []):
            if ev.get("type") not in ("creak", "edge_contact", "site_found", "record", "extraction"):
                print("   EVENT", short(ev, 160))
        for m in r.get("messages", []):
            print("   MSG", short(m, 200))
        stop = r.get("stopped")
        import re
        strip_now = " ".join(str(m.get("text", "")) for m in r.get("messages", []))
        opened = re.search(r"(SHALLOW|MIDDLE|DEEP) is open", strip_now)
        if stop == "paused" and opened and bands:
            b = bot.send(session, log, {"command": "order", "order": "depth", "band": opened.group(1).lower()})
            if "SEND ANYWAY" in str(b.get("message", "")) + str(b.get("refusal", "")):
                b = bot.send(session, log, {"command": "order", "order": "answer", "button": "SEND ANYWAY"})
            print("   NAV changes band to", opened.group(1), "->", short(b.get("message", b.get("refusal", "")), 120))
            if b.get("ok"):
                rr = bot.send(session, log, {"command": "run", "seconds": 5.0, "speed": 1})
                spent += 5.0
                extra.clear(); continue
        msgs = " ".join(str(m.get("text", "")) for m in r.get("messages", []))
        if any(p.get("kind") == "lock" for p in r.get("state", {}).get("prompts", [])) or stop in ("new_lock", "lock_card_open", "new_prompt"):
            continue
        if stop == "siren_hunting_speed_dropped":
            print("   NAV a Siren is hunting: back to normal speed"); speed = 1.0; continue
        if stop in ("time_elapsed",) or (stop == "paused" and "Rock" in msgs) or (stop == "paused" and "rock" in " ".join(r.get("state", {}).get("strip", []))):
            if stop == "paused":
                # the rock that stopped us is ahead on the leg we were sailing: remember it for the replot
                now = [c for c in r["state"]["crafts"] if c.get("selected")][0]["pos"]
                d = math.dist(now, path[0]) or 1.0
                cell = st.get("chart", {}).get("cell_m", 40.0); own = (int(now[0] // cell), int(now[1] // cell))
                for step_m in (25, 45, 65):
                    c = (int((now[0] + (path[0][0] - now[0]) / d * step_m) // cell), int((now[1] + (path[0][1] - now[1]) / d * step_m) // cell))
                    if c != own:
                        extra.add(c)
                print("   NAV replot round rock at", [round(x) for x in now])
            continue
        print("NAV stopped:", stop, short({k: v for k, v in r.items() if k in ("error", "refusal")}, 200)); break
    st = bot.send(session, log, {"command": "state"})
    if not quiet:
        readout(st)
    return st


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
        elif kind == "nav":
            target, _, rest = arg.partition("@")
            spd, _, mx = rest.partition("/")
            nav(session, log, pts(target)[0], float(spd or 4), float(mx or 240))
        elif kind == "b":
            r = bot.send(session, log, {"command": "order", "order": "depth", "band": arg})
            msg = str(r.get("message", "")) + str(r.get("refusal", ""))
            if "SEND ANYWAY" in msg:
                r = bot.send(session, log, {"command": "order", "order": "answer", "button": "SEND ANYWAY"})
                msg += " -> " + str(r.get("message", ""))
            print("BAND", arg, "->", short(msg, 200))
            rr = bot.send(session, log, {"command": "run", "seconds": 5.0, "speed": 1})
            for m in rr.get("messages", []):
                print("   MSG", short(m, 200))
        elif kind == "s":
            readout(bot.send(session, log, {"command": "state"}))
        elif kind == "L":
            st = bot.send(session, log, {"command": "state"})
            print("LOOK strip:", [short(x, 200) for x in st.get("strip", [])[-2:]])
            for pg in st.get("controls", []):
                if pg["page"] not in ("craft", "route", "acoustics", "tools"):
                    print("  WHEEL", pg["name"], [(c["label"], c["enabled"], c.get("reason", "")[:100]) for c in pg["controls"] if c["label"] not in ("STATUS",) and not c["label"].startswith(("\u2191", "\u2193"))])
            print("  OBJECT BUTTONS", short(st.get("object_controls"), 500))
        elif kind == "S":
            print(json.dumps(bot.send(session, log, {"command": "state"}), indent=1))


if __name__ == "__main__":
    main()
