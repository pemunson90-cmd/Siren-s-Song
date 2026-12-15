extends RefCounted
# Arc 1 tactical map expansion for Fold 7 (~10:9) proportions.
# Scales legacy 1600x960 opening operations (ids 0, 2, 3, 4, 5) to full tactical
# arenas so Quietus and both drones have room to flank, triangulate, and use depth
# bands without crowding the edges. Op 1 is already 2000x2400 and is left untouched.
# Also staggers Op 5 Siren patrol phases so their timelines are no longer identical.
# Seam: OperationCatalog.make() calls apply(m, id) right after PhotoOps.apply().
# Pat, 14 Dec 2026 ("Cant we do 1 and 2 with toggles in options where they differ?"):
# runs only when Settings > BALANCE TESTS > SHELF MAPS is GEMINI. Codex's take is shelf_map.gd.
const BASE_SIZE:=Vector2(1600.0,960.0)
const TARGETS:={
	0:Vector2(2400.0,2160.0),
	2:Vector2(2400.0,2160.0),
	3:Vector2(2400.0,2160.0),
	4:Vector2(2640.0,2360.0),
	5:Vector2(2640.0,2360.0),
}

static func _pt(v:Vector2,sx:float,sy:float)->Vector2:
	return Vector2(roundf(v.x*sx),roundf(v.y*sy))

static func _rect(r:Rect2,sx:float,sy:float)->Rect2:
	return Rect2(_pt(r.position,sx,sy),Vector2(roundf(r.size.x*sx),roundf(r.size.y*sy)))

static func _scale_points(arr:Array,sx:float,sy:float)->Array:
	var out:Array=[]
	for item in arr:
		out.append(_pt(item,sx,sy) if item is Vector2 else item)
	return out

static func _scale_rocks(arr:Array,sx:float,sy:float)->Array:
	var out:Array=[]
	for r in arr:
		out.append(_rect(r,sx,sy) if r is Rect2 else r)
	return out

static func _scale_finding(finding:Dictionary,sx:float,sy:float)->void:
	if finding.has("pts") and finding.pts is Array:
		finding.pts=_scale_points(finding.pts,sx,sy)
	if finding.has("pos") and finding.pos is Vector2:
		finding.pos=_pt(finding.pos,sx,sy)

static func apply(m:Dictionary,id:int)->void:
	if preload("res://src/simulation/balance_toggles.gd").choice("test_shelf_maps")!=2 or not TARGETS.has(id):return
	var current:Vector2=m.get("world_size",BASE_SIZE)
	if current.x>BASE_SIZE.x+1.0 or current.y>BASE_SIZE.y+1.0:return
	var target:Vector2=TARGETS[id]
	var sx:float=target.x/maxf(1.0,current.x)
	var sy:float=target.y/maxf(1.0,current.y)
	m["world_size"]=target
	# Expanded legacy maps use the same archived region shape as Split Channel.
	m["region_revision"]=1
	# Missions without an authored start begin at the legacy home point; scale that too.
	m["start"]=_pt(m.get("start",Vector2(140,800)),sx,sy)
	if m.has("extraction"):
		if m.extraction is Vector2:m.extraction=_pt(m.extraction,sx,sy)
		elif m.extraction is Rect2:m.extraction=_rect(m.extraction,sx,sy)
		elif m.extraction is Dictionary and m.extraction.has("pos") and m.extraction.pos is Vector2:
			m.extraction.pos=_pt(m.extraction.pos,sx,sy)
	if m.has("rocks") and m.rocks is Array:m.rocks=_scale_rocks(m.rocks,sx,sy)
	if m.has("depth_geometry") and m.depth_geometry is Dictionary:
		for band in m.depth_geometry:
			var layer=m.depth_geometry[band]
			if layer is Dictionary and layer.has("rocks") and layer.rocks is Array:
				layer.rocks=_scale_rocks(layer.rocks,sx,sy)
	if m.has("thermal_fronts") and m.thermal_fronts is Array:
		for front in m.thermal_fronts:
			if front is Dictionary and front.has("area") and front.area is Rect2:
				front.area=_rect(front.area,sx,sy)
	if m.has("sirens") and m.sirens is Array:
		for idx in m.sirens.size():
			var s=m.sirens[idx]
			if not s is Dictionary:continue
			for key in ["pos","home","goal"]:
				if s.has(key) and s[key] is Vector2:s[key]=_pt(s[key],sx,sy)
			for key in ["patrol_points","route"]:
				if s.has(key) and s[key] is Array:s[key]=_scale_points(s[key],sx,sy)
			# Op 5 (Song Convergence): stagger Siren patrol starting indices so timelines diverge.
			if id==5 and idx>0 and s.has("patrol_points") and s.patrol_points is Array and s.patrol_points.size()>1:
				var pts:Array=s.patrol_points
				var shift:int=idx%pts.size()
				if shift>0:
					var rotated:Array=pts.slice(shift)+pts.slice(0,shift)
					s.patrol_points=rotated
					s.pos=rotated[0];s.home=rotated[0];s.goal=rotated[0]
	if m.has("objectives") and m.objectives is Array:
		for o in m.objectives:
			if not o is Dictionary:continue
			if o.has("pos") and o.pos is Vector2:o.pos=_pt(o.pos,sx,sy)
			if o.has("subject") and o.subject is Dictionary and o.subject.has("features") and o.subject.features is Array:
				for feat in o.subject.features:
					if feat is Dictionary and feat.has("finding") and feat.finding is Dictionary:
						_scale_finding(feat.finding,sx,sy)
	if m.has("photo_hidden") and m.photo_hidden is Array:
		for h in m.photo_hidden:
			if not h is Dictionary:continue
			if h.has("pos") and h.pos is Vector2:h.pos=_pt(h.pos,sx,sy)
			if h.has("subject") and h.subject is Dictionary and h.subject.has("features") and h.subject.features is Array:
				for feat in h.subject.features:
					if feat is Dictionary and feat.has("finding") and feat.finding is Dictionary:
						_scale_finding(feat.finding,sx,sy)
	for list_key in ["emitters","ambient_sources","anchors","beacons","zones"]:
		if not m.has(list_key) or not m[list_key] is Array:continue
		for item in m[list_key]:
			if not item is Dictionary:continue
			if item.has("pos") and item.pos is Vector2:item.pos=_pt(item.pos,sx,sy)
			if item.has("area") and item.area is Rect2:item.area=_rect(item.area,sx,sy)
	# The courier route follows any map size through shelf_map.world_point (Codex, 11 Dec 2026).
