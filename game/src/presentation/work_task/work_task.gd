extends RefCounted
const Names=preload("res://src/names.gd")
# 119 (audit 091 F3/F5/F13) AI-DESIGNED presentation of the player's chosen work.
# Reads only public projections (observable sites, own craft, the selected
# craft's camera context, own capture clocks, observed industrial load).
# It never issues, reorders or retargets an order and changes no rule.
const Rules=preload("res://src/campaign/encounters/choir_rules.gd")
const NAMES=Names.UNIT_NAMES
const LETTERS=Names.UNIT_LETTERS
static func choice_name(name:String)->String:
	return "DISCONNECT" if name=="DRILL FEED DISCONNECT" else name

# Plain public sites only; projected stations keep their own controls.
static func pinnable(subject:Dictionary)->bool:
	return subject.get("kind","")=="objective" and int(subject.get("index",-1))>=0 and subject.get("subkind","") in ["","actuator"]

static func pin(sim,subject:Dictionary)->Dictionary:
	if not pinnable(subject):return {}
	return {"index":int(subject.index),"owner":sim.selected}

static func site(sim,task:Dictionary)->Dictionary:
	if task.is_empty():return {}
	var sites=sim.observable_sites()
	var index=int(task.get("index",-1))
	return sites[index] if index>=0 and index<sites.size() else {}

static func bands_of(o:Dictionary)->Array:
	var bands=o.get("subject",{}).get("bands",[]) if o.get("subject") is Dictionary else []
	return bands if not bands.is_empty() else (preload("res://src/photo_depth/band_table.gd").SHOOT_BANDS.duplicate() if o.get("subject") is Dictionary and not o.subject.is_empty() else [int(o.get("band",1))])

static func label(sim,o:Dictionary)->String:
	return sim.Photo.label(o).to_upper() if not o.is_empty() else ""

static func live(sim,task:Dictionary)->bool:
	var o=site(sim,task)
	return not o.is_empty() and not o.get("captured",false)

# The selected craft's CAMERA would start a different optional job while the
# craft owns an unfinished chosen task: report why it is held, else "".
static func held_reason(sim,task:Dictionary)->String:
	if not live(sim,task) or sim.selected!=int(task.owner):return ""
	var context=sim.camera_context();var target=int(context.get("target",-1))
	if target<0 or target==int(task.index) or target>=sim.mission.objectives.size():return ""
	var other=sim.observable_sites()[target]
	if not other.get("optional",false):return ""
	return "%s HELD · %s is the chosen task · open %s to work it instead"%[action_verb(site(sim,task)),label(sim,site(sim,task)),label(sim,other)]

static func receiver_index(sim,subject:Dictionary)->int:
	if not pinnable(subject):return -1
	var index=int(subject.index)
	return index if is_passive_receiver(site(sim,{"index":index})) else -1

static func is_passive_receiver(o:Dictionary)->bool:
	return o.get("kind","")=="receiver" and o.get("site_id","")!="rendezvous"

# CAMERA inside an object's own projection works only that object.
static func object_reason(sim,index:int)->String:
	var o=site(sim,{"index":index})
	var context=sim.receiver_context(index) if is_passive_receiver(o) else sim.camera_context()
	var target=int(context.get("target",-1))
	if target==index:return "" if context.get("ready",false) else str(context.get("text",""))
	var sites=sim.observable_sites()
	if index<0 or index>=sites.size():return "No site"
	var u=sim.units[sim.selected]
	if o.get("captured",false) and not o.get("repeatable",false):return "%s already complete"%label(sim,o)
	var bands=bands_of(o)
	if u.band not in bands:return "%s needs %s · %s is %s"%[label(sim,o),sim.Depth.NAMES[bands[0]],NAMES[sim.selected],sim.Depth.NAMES[u.band]]
	var reach=sim.Photo.reach(sim,sim.selected)
	var distance=u.pos.distance_to(o.pos)
	if distance>reach:return "%s · %dm / %dm reach"%[label(sim,o),roundi(distance),roundi(reach)]
	if target>=0 and target<sites.size():return "%s aims at %s · turn or move toward %s"%[action_verb(o),label(sim,sites[target]),label(sim,o)]
	return str(context.get("text","Not ready"))

# WP-36: true only while some craft is actually working the chosen task (its capture clock runs).
static func working(sim,task:Dictionary)->bool:
	return not site(sim,task).is_empty() and sim.capture_at_target(int(task.index)).unit>=0

static func state(sim,task:Dictionary)->String:
	var o=site(sim,task)
	if o.is_empty():return ""
	var owner=int(task.owner)
	var work=sim.capture_at_target(int(task.index))
	if work.unit>=0:return "WORKING %s %.1f / %ds"%[LETTERS[work.unit],work.elapsed,roundi(work.duration)]
	if o.get("captured",false):return "DONE"
	if not sim.units[owner].alive:return "OWNER LOST"
	if owner==sim.selected:
		var reason=object_reason(sim,int(task.index))
		return "READY" if reason.is_empty() else reason
	var u=sim.units[owner];var bands=bands_of(o)
	if u.band not in bands:return "NEEDS %s"%sim.Depth.NAMES[bands[0]]
	return "%dm / %dm reach"%[roundi(u.pos.distance_to(o.pos)),roundi(sim.Photo.reach(sim,owner))]

# One persistent status line: what, who, where it needs them, progress or refusal.
static func line(sim,task:Dictionary)->String:
	var o=site(sim,task)
	if o.is_empty():return ""
	var owner=int(task.owner);var u=sim.units[owner]
	return "TASK · %s · %s · %s · %dm · %s"%[label(sim,o),NAMES[owner],"/".join(bands_of(o).map(func(b):return sim.Depth.NAMES[b])),roundi(u.pos.distance_to(o.pos)),state(sim,task)]

static func result_line(result:Dictionary)->String:
	if result.is_empty():return ""
	return "LAST · %s · %s · %s"%[result.owner,"ACCEPTED" if result.ok else "REFUSED",result.text]

# Recipient and actionable refusal in the object projection center.
static func captions(sim,subject:Dictionary)->Array:
	var lines=["BY "+NAMES[sim.selected]]
	if pinnable(subject):
		var reason=object_reason(sim,int(subject.index))
		var work=sim.capture_at_target(int(subject.index))
		lines.append(("WORKING %s %.1f/%ds"%[LETTERS[work.unit],work.elapsed,roundi(work.duration)]) if work.unit>=0 else action_verb(site(sim,{"index":int(subject.index)}))+" READY" if reason.is_empty() else short_reason(sim,int(subject.index),reason))
	return lines

# Put the actionable requirement first; object identity is already in the ring.
static func short_reason(sim,index:int,reason:String)->String:
	var sites=sim.observable_sites()
	if index<0 or index>=sites.size():return "NO SITE"
	var o=sites[index];var bands=bands_of(o);var u=sim.units[sim.selected]
	if u.band not in bands:return "NEEDS "+sim.Depth.NAMES[bands[0]]
	var distance=u.pos.distance_to(o.pos);var reach=sim.Photo.reach(sim,sim.selected)
	if distance>reach:return "RANGE %dm / %dm"%[roundi(distance),roundi(reach)]
	if not is_passive_receiver(o) and int(sim.camera_context().get("target",-1))!=index:return action_verb(o)+" AIMS ELSEWHERE"
	return reason

# Observed moving load: confirmed motion, escort hold, last fix or arrival.
static func load_status(sim)->String:
	if not sim.has_method("choir_context"):return ""
	var info=sim.choir_context()
	if info.is_empty() or info.load.is_empty():return ""
	var body=info.load;var name=str(body.name)
	if body.state=="arrived":return "%s · ARRIVED · CONFIRMED"%name
	if body.age>=1.:return "%s · LAST FIX %ds · %s · arrival not confirmed"%[name,int(body.age),str(body.state).to_upper()]
	if body.state!="transit":return "%s · %s"%[name,str(body.state).to_upper()]
	var mid=int(sim.mission.get("id",-1))
	if not Rules.ESCORT.has(mid):return "%s · TRANSIT · OBSERVED"%name
	var radius=float(Rules.ESCORT[mid]);var nearest=-1;var best=INF
	for id in sim.units.size():
		var unit=sim.units[id]
		if unit.alive and unit.pos.distance_to(body.pos)<best:best=unit.pos.distance_to(body.pos);nearest=id
	if nearest<0:return "%s · HELD · no living escort"%name
	if best<=radius:return "%s · MOVING · ESCORT %s %dm / %dm"%[name,LETTERS[nearest],roundi(best),roundi(radius)]
	return "%s · HELD · needs a craft within %dm · nearest %s %dm"%[name,roundi(radius),LETTERS[nearest],roundi(best)]

# Compact chart tag beside the load itself.
static func load_tag(sim)->String:
	var full=load_status(sim)
	if full.is_empty():return ""
	var name=str(sim.choir_context().load.name)
	return full.trim_prefix(name+" · ")

# The shared work control names what this public site actually does.
static func action_verb(o:Dictionary)->String:
	if o.get("site_id","")=="rendezvous":return "DECODE"
	if o.has("glass_effect"):return "WORK"
	if o.get("kind","") in ["receiver","exchange"]:return "LISTEN" if o.kind=="receiver" else "DECODE"
	if o.get("own_origin",false):return "TRANSMIT"
	if o.get("kind","")=="actuator":return "OPERATE"
	if o.get("kind","")=="uplink":return "LINK"
	return "PHOTO" if o.get("subject") is Dictionary else "RECORD"
