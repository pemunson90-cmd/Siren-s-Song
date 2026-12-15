extends RefCounted
# [AI-DESIGNED] A8 step 2 (code audit, Pat approved 2026-11-12): the one place
# that turns pointer, touch, mouse-wheel and keyboard events into dive actions.
# It used to live inside main.gd.
#
# What it does, unchanged: routes an event through the debug console, the
# optical feed, the HUD panels and the chart gesture, in that order; turns taps
# on the chart into torpedo shots, decoy drops or target pickers; zooms the
# chart; and handles Escape and Space. Each function takes the host (main.gd or
# a session subclass) and reaches the dive through the host's own fields and
# methods. main.gd keeps thin methods with the engine's names that forward here.
const Words=preload("res://src/presentation/hud_words.gd")
const ReleaseControls=preload("res://src/presentation/release_controls.gd")
static func _retired_control_at(host,point:Vector2) -> bool:
	var guard=host.mission_hud.guard
	var feed=host.ocean.optical_feed
	return (guard!=null and guard.undo_seat.blocks_chart_press(point)) or (feed!=null and feed.toggle_seat.blocks_chart_press(point))
static func _primary_press(event:InputEvent) -> bool:
	return (event is InputEventScreenTouch and event.pressed and not event.canceled) or (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT)
static func input(host,event:InputEvent) -> void:
	if host.debug_console!=null and host.debug_console.input(event):host.get_viewport().set_input_as_handled();return
	if host.debug_console!=null and host.debug_console.panel.visible:return
	if host.screen!="mission":return
	# WP-145: a tip card's own zone is its taps, even where it overlaps the viewfinder panel
	var on_card:bool="position" in event and host.mission_hud.hints.blocks(event.position)
	if not on_card and host.ocean.optical_feed.route_input(event):host.get_viewport().set_input_as_handled();return
	if host.mission_hud.contact_touch.feed(host.mission_hud.contact_scroll,event):host.get_viewport().set_input_as_handled();return
	if host.mission_hud.owns_pointer(event):host.get_viewport().set_input_as_handled();return
	if host.mission_hud.fleet.handle_input(event):host.get_viewport().set_input_as_handled();return
	if host.advanced_orders:
		host.map_gesture.cancel();host.knock_press.clear()
		if host.mission_hud.popup_input(event):host.get_viewport().set_input_as_handled()
		return
	if not host.map_gesture.active():return
	var pressed=(event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed)
	if pressed and (not host.ocean.get_global_rect().has_point(event.position) or host.mission_hud.blocks(event.position)):
		host.map_gesture.cancel();return
	if host._map_event(event):host.get_viewport().set_input_as_handled()
static func gui_input(host,event: InputEvent) -> void:
	if host.screen!="mission": return
	if event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag:
		if host.mission_hud.blocks(event.position+host.global_position):return
	if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and event.pressed and Rect2(host.ocean.position,host.ocean.size).has_point(event.position):
		host.map_gesture.cancel(); host.ocean.zoom_at(1.2 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.0/1.2,event.position-host.ocean.position); host._view_changed(); host.accept_event(); return
	if _primary_press(event) and Rect2(host.ocean.position,host.ocean.size).has_point(event.position):
		if _retired_control_at(host,event.position+host.global_position) or host._map_event(event,true):host.accept_event()
static func map_event(host,event: InputEvent,local_event: bool=false) -> bool:
	if event.device==InputEvent.DEVICE_ID_EMULATION: return false
	if event is InputEventScreenTouch and event.canceled: host.map_gesture.cancel(); host.knock_press.clear(); return true
	var kind=""; var index=-1; var point=Vector2.ZERO
	if event is InputEventScreenTouch:
		kind="press" if event.pressed else "release"; index=event.index; point=event.position
	elif event is InputEventScreenDrag:
		kind="move"; index=event.index; point=event.position
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		kind="press" if event.pressed else "release"; point=event.position
	elif event is InputEventMouseMotion and host.map_gesture.active():
		kind="move"; point=event.position
	if kind.is_empty(): return false
	if local_event: point+=host.global_position
	if kind=="press" and not host.map_gesture.active():
		host.knock_press={"armed":host.knock_armed,"decoy":host.decoy_armed,"unit":host.sim.selected,"key":host.ocean.knock_aim_key(point-host.ocean.global_position) if host.knock_armed else -1}
	var action=host.map_gesture.feed(kind,index,point)
	if action.has("zoom"): host.ocean.zoom_at(action.zoom,action.anchor-host.ocean.global_position)
	if action.has("pan"): host.ocean.pan_chart(action.pan)
	if action.get("navigation",false): host._view_changed()
	if action.has("tap") and host.ocean.get_global_rect().has_point(action.tap) and not host.mission_hud.blocks(action.tap):
		# WP-115 (critic B round 8): a tap within UiStyle.TAP_AFTER_CLOSE_MS of a card or prompt closing is its closing tap's
		# echo, not a chart tap: it places no marker and orders nothing.
		if host.mission_hud.tap_just_after_close():host.knock_press.clear();return true
		if host.knock_armed or host.knock_press.get("armed",false):
			if host.knock_armed and host.knock_press.get("armed",false):host._target_knockdown(action.tap,host.knock_press.get("key",-1))
			host.knock_press.clear(); return true
		if host.decoy_armed or host.knock_press.get("decoy",false):
			if host.decoy_armed and host.knock_press.get("decoy",false) and host.knock_press.get("unit",-1)==host.sim.selected:
				var drop:Vector2=host.ocean.map_position(action.tap-host.ocean.global_position)
				# WP-148: a tap on or near the marked working point drops the decoy exactly there.
				if host.decoy_marker!=Vector2.INF and (action.tap-host.ocean.global_position).distance_to(host.ocean.screen_position(host.decoy_marker))<=host.ui_touch_height*.75:drop=host.decoy_marker
				host._order("decoy",{"point":drop})
			host.knock_press.clear(); return true
		# UI review B6: an open contact card is closed by any other tap on the chart, and that tap does nothing else.
		var card=host.mission_hud.contact_card
		if card!=null and card.is_open():card.close();host.knock_press.clear();return true
		var targets=host.ocean.contexts_at(action.tap-host.ocean.global_position,host.ui_touch_height)
		# A drawn (observed) contact alone under the finger opens its card; beside a craft or site it is one more choice (contexts_at).
		if targets.size()==1 and targets[0].kind=="contact":
			if not host.ocean.information_at(action.tap-host.ocean.global_position):card.open(int(targets[0].key));return true
			targets=[]
		if not targets.is_empty():
			host.mission_hud.open_targets(targets);return true
		# WP-45: the extraction circle and its label send the selected craft there, never a silent tap.
		if host.ocean.extraction_at(action.tap-host.ocean.global_position,host.ui_touch_height):host.mission_hud.guard.tap_extraction();return true
		# Drawn information owns its tap even when it has no command target.
		if host.ocean.information_at(action.tap-host.ocean.global_position):return true
		var world=host.ocean.map_position(action.tap-host.ocean.global_position)
		if Rect2(Vector2.ZERO,host.ocean.world_size()).has_point(world):water_tap(host,world)
		else:outside_tap(host)
	if action.has("ended") or action.has("tap"):host.knock_press.clear()
	return true
# WP-97: a leg has no length limit in the rules; the one tap that used to order nothing and say nothing is a tap past
# the edge of the operation area (the chart can be panned or zoomed out beyond it). It now says why, and the line stays
# until the next tap replaces it.
const OUTSIDE_TAP="Outside the operation area: no route can reach there. Tap inside the chart edge, or zoom in to place the point."
static func outside_tap(host)->void:
	if host.sim.outcome.is_empty():host.sim.message=OUTSIDE_TAP;host._refresh()
# WP-69: a tap on open water that orders nothing (no route set, no marker, no refusal line) names what a water
# tap needs. The stale status line is cleared first so a silent refusal cannot hide behind an old message.
static func water_tap(host,world:Vector2)->void:
	var sim=host.sim
	var guard=host.mission_hud.guard
	var unit:Dictionary=sim.units[sim.selected]
	var route_before:Array=unit.route.duplicate()
	var marker_before:bool=not guard.pending.is_empty()
	sim.message=""
	guard.tap_water(world)
	if not sim.message.is_empty() or not guard.pending.is_empty() or marker_before:return
	if sim.selected>=sim.units.size() or sim.units[sim.selected].route!=route_before:return
	sim.message=Words.TEXT.tap_over if not sim.outcome.is_empty() else Words.TEXT.tap_idle
	host._refresh()
# WP-104: the press that closed a craft's order wheel, handed to the chart as a normal press (the wheel is already
# closed). Its release then gives the tap its usual meaning: route, route prompt, craft or site card, rock answer.
# `origin` is where the wheel's blocker sits, so event.position+origin is the screen point. Returns whether the chart took it.
static func press_through(host,event:InputEvent,origin:Vector2) -> bool:
	var point:Vector2=event.position+origin
	var press=event.duplicate();press.position=point
	if press is InputEventMouse:press.global_position=point
	# A craft's own fleet chip takes the press first, as it does when no wheel is open.
	if host.mission_hud.fleet.handle_input(press):return true
	if not host.ocean.get_global_rect().has_point(point) or host.mission_hud.blocks(point):return false
	if _retired_control_at(host,point):return true
	return map_event(host,press)
static func target_knockdown(host,point: Vector2,intended:int=-2) -> void:
	var chosen=host.ocean.knock_aim_key(point-host.ocean.global_position) if intended==-2 else intended
	if chosen<0 or not host.ocean.knock_visible_targets().any(func(c):return c.key==chosen):
		host.sim.message=preload("res://src/presentation/threat_read/threat_read.gd").torpedo_refusal(host.sim,chosen)  # WP-131: say why
		for id in host.sim.contacts:
			var contact=host.sim.contacts[id]
			if host.sim.elapsed-contact.time>=.3:continue
			if host.ocean.screen_position(contact.pos).distance_to(point-host.ocean.global_position)>maxf(host.ui_touch_height/2,43*host.ocean.world_scale):continue
			if contact.get("mode","") in ["DISRUPTED","PINNED"]:
				host.sim.message="S%d %s · shot declined · no torpedo spent"%[int(id)+1,"stunned by EMP" if contact.mode=="DISRUPTED" else "already snared"]
				break
			var distance=host.sim.units[0].pos.distance_to(contact.pos)
			if distance>host.sim.KNOCK_RANGE:
				host.sim.message="S%d out of range · %dm / %dm · no torpedo spent"%[int(id)+1,ceili(distance),roundi(host.sim.KNOCK_RANGE)]
				break
		host.targeting_feedback=host.sim.message; host._refresh(); return
	host._order("knock",{"target":chosen})
static func chart_zoom(host,factor: float) -> void:
	host.map_gesture.cancel(); host.ocean.zoom_at(factor,host.ocean.size/2); host._view_changed()
static func view_changed(host) -> void:
	host._refresh()
	host._save_dive()
	ReleaseControls.debug_print(["SS_VIEW zoom=",snappedf(host.ocean.chart_camera.zoom,0.01)," center=",host.ocean.chart_camera.center])
	host.call_deferred("_report_targets")
static func unhandled_key(host,event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
		if host._frontend_back():host.get_viewport().set_input_as_handled();return
	if host.screen=="program":
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE: host.route_editor.close()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		# SPACE pauses only live play; menus, briefing and settings never touch mission pause.
		if event.keycode==KEY_SPACE and host.screen=="mission": host._pause()
		# Escape is Android Back: close what is open, else the dive's MENU button.
		if event.keycode==KEY_ESCAPE:preload("res://src/presentation/back_exit/back_levels.gd").dive(host)
