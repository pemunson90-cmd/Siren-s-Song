extends SceneTree
const Settings = preload("res://src/presentation/frontend/frontend_settings.gd")
var bad := 0
var g
func _initialize() -> void:
	call_deferred("run")
func frames(n: int = 3) -> void:
	for i in n:
		await process_frame
func expect(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok: bad += 1
func mouse(at: Vector2, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = at
	e.global_position = at
	e.pressed = pressed
	root.push_input(e, true)
func tap(at: Vector2) -> void:
	mouse(at, true)
	await frames(1)
	mouse(at, false)
	await frames(3)
func aims_at_water(p: Vector2) -> bool:
	var ocean = g.ocean
	var local: Vector2 = p - ocean.global_position
	var world: Vector2 = ocean.map_position(local)
	return ocean.get_global_rect().has_point(p) and not g.mission_hud.blocks(p) and Rect2(Vector2.ZERO, ocean.world_size()).has_point(world) and not g.sim.blocked(world, 30) and ocean.contexts_at(local,g.ui_touch_height).is_empty() and not ocean.extraction_at(local,g.ui_touch_height) and not ocean.information_at(local)
func seed_route() -> void:
	var s = g.sim
	var u: Dictionary = s.units[0]
	for r in [100., 150., 210.]:
		for k in 24:
			var q: Vector2 = u.pos + Vector2.from_angle(TAU*k/24.0)*r
			if not Rect2(Vector2.ZERO, g.ocean.world_size()).has_point(q) or s.blocked(q,30) or not s._player_leg_safe(u.pos,q):continue
			g.mission_hud.guard.tap_water(q)
			if s.route_goals().size()==1:return
func optics_case() -> void:
	var s = g.sim
	var feed = g.ocean.optical_feed
	var target: Dictionary = s.mission.objectives[0]
	var subject: Dictionary = target.get("subject",{})
	var facing: float = float(subject.get("facing",0.0))
	s.units[0].pos = target.pos+Vector2.from_angle(facing)*100.0
	s.units[0].angle = s.units[0].pos.angle_to_point(target.pos)
	s.units[0].vel=Vector2.ZERO
	s.units[0].route=[]
	s.units[0].erase("route_plan")
	g.mission_hud.guard.reset()
	feed.compact=false
	g.ocean.optical_suppressed=false
	g._refresh()
	g.ocean._process(0.0)
	await frames(5)
	var old: Rect2=Rect2(feed.global_position+feed.toggle_rect.position,feed.toggle_rect.size)
	print("Optics live=",feed.is_visible_in_tree()," FOLD seat=",old)
	if not feed.is_visible_in_tree() or not old.has_area():
		printerr("UNTESTED: no rendered FOLD control in this environment");bad+=1
		return
	mouse(old.get_center(),true)
	await frames(1)
	g.ocean.optical_suppressed=true
	g.ocean._process(0.0)
	await frames(1)
	mouse(old.get_center(),false)
	await frames(1)
	expect(s.route_goals().is_empty() and g.mission_hud.guard.pending.is_empty(),"FOLD press then panel removal before release: no waypoint")
	var point:=Vector2.INF
	for offset in [Vector2.ZERO,Vector2(-18,0),Vector2(18,0),Vector2(0,10),Vector2(0,-10)]:
		var q:Vector2=old.get_center()+offset
		if old.has_point(q) and aims_at_water(q):
			point=q;break
	if not point.is_finite():
		printerr("UNTESTED: former FOLD seat is not clear chart water in this fixture");bad+=1
		return
	await tap(point)
	expect(s.route_goals().is_empty() and g.mission_hud.guard.pending.is_empty(),"new immediate tap at vacated FOLD seat: no chart order or marker")
func run() -> void:
	root.size = Vector2i(1092, 984)
	await frames()
	Settings.current["mirrored_hud"] = false
	g = load("res://scenes/main.tscn").instantiate()
	g.capture_scenario = "input-route-local-fixture"
	root.add_child(g)
	await frames()
	g.set_process(false)
	g._start_mission(0)
	await frames()
	g.sim.paused = true
	g.sim.sirens = []
	g.sim.contacts = {}
	g.mission_hud.hints.dismiss()
	g.mission_hud.guard.reset()
	var world: Vector2 = g.ocean.world_size()
	var spot := world * Vector2(0.5,0.46)
	for k in 30:
		if g.sim.blocked(spot,50):spot.x += 25
	g.sim.units[0].pos = spot
	g.sim.units[0].vel = Vector2.ZERO
	g.sim.units[0].route = []
	g.sim.units[0].erase("route_plan")
	g.ocean.fit_chart()
	g._refresh()
	await frames()
	seed_route()
	await frames()
	var guard = g.mission_hud.guard
	var start: Array = g.sim.route_goals().duplicate(true)
	expect(start.size() == 1 and guard.undo_button.visible,"fixture has one route point and visible UNDO")
	if start.size()!=1 or not guard.undo_button.visible: quit(2);return
	var at: Vector2 = guard.undo_button.get_global_rect().get_center()
	await tap(at)
	expect(g.sim.route_goals().is_empty(),"stable UNDO still restores the prior empty route")
	seed_route()
	await frames()
	start=g.sim.route_goals().duplicate(true)
	at=guard.undo_button.get_global_rect().get_center()
	print("UNDO seat ",guard.undo_button.get_global_rect()," point ",at," route ",start)
	mouse(at,true)
	await frames(1)
	guard.undo["until"] = -1
	g._refresh()
	await frames(1)
	print("Expired visible=",guard.undo_button.visible," chart_owned=",g.map_gesture.active()," world=",g.ocean.map_position(at-g.ocean.global_position)," water=",aims_at_water(at))
	mouse(at,false)
	await frames()
	expect(g.sim.route_goals() == start,"press on visible UNDO then expire before release: no waypoint")
	var stale_at := at
	# A distinct immediate down after the frame changed can go to water on the old build.
	if aims_at_water(stale_at):
		await tap(stale_at)
		print("Old UNDO position tapped; route now ",g.sim.route_goals())
		expect(g.sim.route_goals()==start and guard.pending.is_empty(),"new immediate tap at visibly vacated UNDO seat: no waypoint")
	else:
		printerr("UNTESTED: former UNDO seat is not navigable water in this fixture");bad+=1
	var before: Array = g.sim.route_goals().duplicate(true)
	var water := Vector2.INF
	var end: Vector2 = before.back().pos if not before.is_empty() else spot
	for y in range(150,int(g.size.y)-200,43):
		for x in range(95,int(g.size.x)-95,47):
			var p := Vector2(x,y)
			var q: Vector2 = g.ocean.map_position(p-g.ocean.global_position)
			if p.distance_to(stale_at)>100 and end.distance_to(q)>65 and aims_at_water(p) and g.sim._player_leg_safe(end,q):
				water = p;break
		if water.is_finite():break
	if not water.is_finite(): printerr("No clear water in fixture");quit(2);return
	await tap(water)
	expect(g.sim.route_goals().size() == before.size()+1,"fresh deliberate water tap appends exactly one")
	await optics_case()
	print("SIREN INPUT FIXTURE FAILURES ",bad)
	quit(1 if bad else 0)
