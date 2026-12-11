extends RefCounted
# 133: EXTRACT / WITHDRAW asks first when any craft is outside recovery. Read-only
# projection of the existing recovery reach (same test as ModuleRecovery.departure);
# reach, loss rules and rewards are unchanged. HOLD resumes the dive, CONFIRM goes
# on exactly as EXTRACT did before. Revert: remove the hook line in main._recovery_route.
const REACH:=65.
const SPEED:=12.
static var confirmed:=false
const Words=preload("res://src/presentation/hud_words.gd")
static func sim_middle()->String:return preload("res://src/names.gd").BANDS[1].to_upper() # WP-161

static func nearest(sim,pos:Vector2)->Dictionary:
 var best:={};var distance:=INF
 for corridor in sim.extraction_corridors():
  var d=pos.distance_to(corridor.pos)
  if d<distance:distance=d;best=corridor
 return best

# One row per craft: name, in (inside recovery reach), lost, distance to the nearest mouth.
static func entries(sim)->Array:
 var rows:=[]
 for id in sim.units.size():
  var u=sim.units[id];var mouth=nearest(sim,u.pos)
  if mouth.is_empty():return []
  var distance=u.pos.distance_to(mouth.pos)
  var inside=u.alive and u.band==1 and u.transition.is_empty() and distance<REACH and u.vel.length()<SPEED and sim.Depth.clear(sim,u.pos,mouth.pos,u.band)
  if u.alive and id>0 and sim.HandPilot.recalled(sim,id):inside=true
  # WP-13: a drone that was never launched is aboard Quietus and comes home with it.
  if sim.DroneBay.aboard(u):inside=true
  rows.append({"name":u.name,"in":inside,"lost":sim.DroneBay.lost(u),"distance":distance,"aboard":sim.DroneBay.aboard(u),"depth":u.alive and not inside and distance<REACH and (u.band!=1 or not u.transition.is_empty())})
 return rows

static func lines(rows:Array)->Array:
 var result:=[]
 for row in rows:
  var name=str(row.name).to_upper()
  if row.get("aboard",false):result.append(name+" · IN · ABOARD")
  elif row.lost:result.append(name+" · OUT · LOST")
  elif row.in:result.append(name+" · IN")
  elif row.get("depth",false):result.append(Words.TEXT.manifest_depth%[name,sim_middle()]) # WP-161: at the mouth but not in MIDDLE
  else:result.append("%s · OUT · %dm TO RECOVERY"%[name,roundi(row.distance)])
 return result

# True when the manifest took over the press. False: carry on exactly as before.
static func intercept(host)->bool:
 if confirmed:confirmed=false;return false
 var sim=host.sim
 if not sim.outcome.is_empty() or host.screen!="mission":return false
 var rows=entries(sim)
 if rows.all(func(r):return r.in) and sim.departure_context().get("reason","")!="carrier":return false
 show(host,rows);return true

static func show(host,rows:Array)->void:
 host.set_meta("manifest_was_paused",host.sim.paused)
 host.sim.paused=true;host.screen="recovery_manifest";host._clear_menu()
 host._menu_text("RECOVERY MANIFEST",24)
 for line in lines(rows):host._menu_text(line,17)
 host._menu_text("OUT means the craft is lost with its cargo when the dive ends. IN craft are recovered.",16)
 host._button(host.menu_footer,"HOLD\nKEEP DIVING",func():_hold(host),"manifest_hold")
 var reason=away_reason(host.sim)
 if reason.is_empty():host._button(host.menu_footer,"CONFIRM\nEND DIVE",func():_confirm(host),"manifest_confirm")
 else:
  host._menu_text(reason,17)
  host._button(host.menu_footer,"CONTINUE\nHEAD FOR RECOVERY",func():_confirm(host),"manifest_confirm")
 host.menu_footer.show()

# 143: END DIVE only when the departure order can end the dive; otherwise say why not.
static func away_reason(sim)->String:
 var context=sim.departure_context()
 if context.available:return ""
 if context.get("reason","") in ["depth","locked","carrier"]:return str(context.text).to_upper()
 var mouth=nearest(sim,sim.units[0].pos)
 if mouth.is_empty():return "QUIETUS IS NOT AT A RECOVERY MOUTH"
 var distance=sim.units[0].pos.distance_to(mouth.pos)
 if distance>=REACH:return "QUIETUS IS %d m FROM RECOVERY"%roundi(distance)
 return "QUIETUS IS NOT READY AT THE RECOVERY MOUTH"

static func _hold(host)->void:
 host.sim.paused=host.get_meta("manifest_was_paused",false)
 host._enter_water()

static func _confirm(host)->void:
 var context=host.sim.departure_context()
 if context.available:
  # Quietus is at a mouth: the same validated departure the module sheet sends.
  host._order("depart",{"confirm":true,"corridor":context.corridor})
  if not host.sim.outcome.is_empty():host._debrief()
  else:host._enter_water()
  return
 # Quietus is away: carry on with the original EXTRACT/WITHDRAW press (route order, dive keeps running).
 host.sim.paused=host.get_meta("manifest_was_paused",false)
 host._enter_water()
 confirmed=true
 host._recovery_route()
 confirmed=false
