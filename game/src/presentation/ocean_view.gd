extends Control
const Names=preload("res://src/names.gd")
const Palette=preload("res://src/presentation/accessibility/palette.gd")
const UiStyle=preload("res://src/presentation/ui_style.gd")
const ArtTable=preload("res://src/presentation/art/art_table.gd")
const Art=preload("res://src/presentation/art/art_renderer.gd")
const RegionTable=preload("res://src/presentation/art/region_table.gd")
const RegionArt=preload("res://src/presentation/art/region_renderer.gd")
const Quality=preload("res://src/presentation/quality/quality_table.gd")
const FeatureViews=preload("res://src/presentation/feature_views.gd")
const RouteNotes=preload("res://src/presentation/route_notes.gd")
const Words=preload("res://src/presentation/hud_words.gd")  # WP-118
const HullBand=preload("res://src/presentation/route_clearance/hull_band.gd")
const Shelf=preload("res://src/presentation/shelf_habitat_view.gd")
const Priced=preload("res://src/presentation/photo_pricing/photo_pricing_overlay.gd")
const RuleOverlay=preload("res://src/photo_rules/rule_overlay.gd")
const Wake=preload("res://src/presentation/wake_crossing_view.gd")
const Recipient=preload("res://src/presentation/warning_recipient_view.gd")
const Concealed=preload("res://src/presentation/concealed_harbour_view.gd")
const Witness=preload("res://src/presentation/witness_evacuation_view.gd")
const EarnedChart=preload("res://src/presentation/earned_chart_view.gd")
const ReleaseControls=preload("res://src/presentation/release_controls.gd")
const Expedition=preload("res://src/presentation/expedition_view.gd")
const Confluence=preload("res://src/presentation/confluence_world.gd")
const WarningChain=preload("res://src/presentation/warning_chain_view.gd")
const Rendezvous=preload("res://src/presentation/rendezvous_view.gd")
# THREAT READ seam: shutter reach, lock countdown chips and drone loss marks (threat_read/).
const ThreatRead=preload("res://src/presentation/threat_read/threat_read.gd")
# Pat, 10 Dec 2026 ("Yes to all", side by side items 2, 5, 6, 8a): bubbles, marine snow, screw, wake and idle motion.
const WaterMotion=preload("res://src/presentation/water_motion.gd")
var water_motion=WaterMotion.new()
var sim
var presenting_mission=true
var optical_feed
var goal_marker
var siren_ray=preload("res://assets/craft/siren_ray.png")
var phase := 0.0
var world_scale := 1.0
var world_offset := Vector2.ZERO
var ocean: Texture2D
var regional_style:Dictionary={}
# QUALITY: only named decorative layers change; evidence and terrain remain intact.
var quality_tier:String=Quality.STANDARD:
	set(value):
		if quality_tier==Quality.normalize(value):return
		quality_tier=Quality.normalize(value)
		queue_redraw()
var quality_gate=preload("res://src/presentation/quality/redraw_gate.gd").new()
var quality_gesture_active:=false
var _quality_visual_key:int=0
var rocks: Array = []
var foundry=preload("res://assets/structures/foundry.png")
var quietus=preload("res://assets/craft/quietus.png")
var basalt=preload("res://assets/materials/basalt.png")
const RockPainter=preload("res://src/presentation/art/rock_painter.gd")
# Presentation-only static contours. Disable to rebuild the identical points on
# every draw; cache retains only the last world extent and never reads sim state.
var _contour_extent := Vector2(-1,-1)
var _contour_points: Array = []
var camera_flash := 0.0
var decoy_targeting:=false
var decoy_marker:=Vector2.INF # WP-148: world point that breaks the lock the armed decoy is for
var knock_targeting:=false
var knock_touch_size:=48.0
var feedback_font_size:=14
var instrument_top:=64.0
var ui_blocked_rects:Array=[]
var goal_avoid_rects:Array=[]  # WP-168: header plates and chips the GOAL bearing chip keeps off
var world_label_rects:Array=[]
var hud_label_bounds:=Rect2()
var _screen_labels:Array=[]
var _siren_bodies:Array=[]
const LabelLayout=preload("res://src/presentation/chart_label_layout.gd")
# WP-129: the HUD cards and plates that float over the chart (tip card, order card, UNDO chip, contact card, Hunt chip, the
# "NEW SIREN TYPE" notice), in this view's coordinates. Pushed by mission_hud and first_siren_cue; chart labels keep off them.
var card_rects:Array=[]
var _strip_sim=null
var _strip_reserve:=0.
var panel_open:=false # WP-141: set by mission_hud while a panel page is open
var notice_rects:Array=[]
var label_targets:Array=[]
# UI review B6: the contact whose card is open (-1 none); drawn with a bracket.
var selected_contact:=-1
# UI review C10: chart labels queue during the world pass, then are placed in priority order and drawn on a backing plate.
var _label_queue:Array=[]
var _label_open:=false
var _lead_pending:Array=[]
const LeadLabels=preload("res://src/presentation/threat_read/lead_labels.gd")
var _tag_rects:Array=[]
const LABEL_PAD:=3.
# Free space kept between two label plates, and between a plate and a panel.
const LABEL_GAP:=4.
# Free space kept between a label plate and the edge of the chart.
const LABEL_EDGE:=6.
# Fog over water the crew has not charted (unknown) or cannot see now (unseen), in cells of FOG_CELL world units.
const FOG_CELL:=40
const FOG_UNKNOWN:=0.38
const FOG_UNSEEN:=0.20
const FOG_COLOR:=Color(0.005,0.014,0.025)
# Pat, 11 Dec 2026, 9:12 PM ET ("Yes to all", Dec 10 review item 7): the fog's shades are worked out at most FOG_RATE
# times a dive second (and when the view or the known water changes), not on every drawn frame.
const FOG_RATE:=10.0
var _fog_key:=[]
var _fog_shade:Dictionary={}
var _fog_mission=null
# The same ruling: a ping's rays are traced once per ping (how far each one runs before cover), not every frame.
var _ping_reach:PackedFloat32Array=PackedFloat32Array()
var _ping_key:=[]
var _ping_last_time:=0.0
var _ping_mission=null
const PRIORITY_THREAT:=0
const PRIORITY_OBJECTIVE:=1
const PRIORITY_OWN:=2
const PRIORITY_LANDMARK:=3
# WP-51: what the warning cards say right now, set by lock_warning.gd and first_siren_cue.gd. While a lock card shows,
# the contact id it states is read out nowhere else, and only the goal, the craft and the Siren keep chart labels.
var lock_card_source:=-1
var first_notice_showing:=false
func warning_showing()->bool:
	return lock_card_source>=0 or first_notice_showing
# Contact readouts without the lock countdown the lock card already states.
func unstated_entries(entries=null)->Array:
	var result:Array=[]
	for entry in (entries if entries!=null else contact_entries()):
		if not (entry.get("locking",false) and entry.key==lock_card_source):result.append(entry);continue
		if not entry.get("report","").is_empty():result.append(entry.merged({"text":entry.plain,"urgent":false,"locking":false},true))
	return result
func _kept_under_lock(text:String,context:Dictionary)->bool:
	# WP-135: an intel route keeps its name under a lock card (an unlabelled dotted line reads as an order)
	return not context.is_empty() or text.length()==1 or text in ["EXTRACTION","WITHDRAWAL"] or text.ends_with(Words.TEXT.intel_route.trim_prefix("%s"))
var threat_bottom=0.
# The threat cards and readouts on screen (mission_hud.threat_rects, set with threat_bottom): the camera panel's top.
var threat_rects_seen:Array=[]
var contact_top=0.
var contacts_in_scroll=false
var optical_suppressed:=false
var command_dock_width:=0.
var command_dock_left:=false
var status_floor:=0.
var planning_size:=Vector2.ZERO
var instrument_height=48.
var oxygen_capacity=100.
var fleet_instruments
var warnings_in_hud=false
var chart_camera=preload("res://src/presentation/chart_camera.gd").new()
const CYAN := Color("72d9d3")
const INK := Color("07141c")
func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	clip_contents=true
	texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
	optical_feed=preload("res://src/presentation/camera_feed.gd").new(); add_child(optical_feed)
	goal_marker=preload("res://src/presentation/goal_bearing/goal_bearing.gd").new();goal_marker.ocean=self;add_child(goal_marker)
	ocean=_floor_texture()
# Dec 10 review item 11 (Pat, 14 Dec 2026 10:16 PM ET, "All four"): the sea floor was drawn pixel by pixel at every
# start. It is now a baked picture of the same pixels (made once from the code below), kept for the whole run.
# The code stays as the fallback if the picture is ever missing.
const FLOOR_PICTURE:="res://assets/materials/ocean_floor_noise.png"
static var _floor_cache:Texture2D
static func _floor_texture()->Texture2D:
	if _floor_cache!=null:return _floor_cache
	if ResourceLoader.exists(FLOOR_PICTURE):_floor_cache=load(FLOOR_PICTURE)
	if _floor_cache!=null:return _floor_cache
	var noise=FastNoiseLite.new()
	noise.seed=7319; noise.frequency=0.024; noise.fractal_octaves=4
	var img=Image.create(800,480,false,Image.FORMAT_RGB8)
	for y in 480:
		for x in 800:
			var n=noise.get_noise_2d(x,y)*0.5+0.5
			var trench=sin(x*0.014+y*0.007+noise.get_noise_2d(x*0.5,y*0.5)*4)*0.5+0.5
			img.set_pixel(x,y,Color(0.025+n*0.028,0.065+n*0.075+trench*0.015,0.085+n*0.075))
	_floor_cache=ImageTexture.create_from_image(img)
	return _floor_cache
func map_position(screen: Vector2) -> Vector2:
	_sync_camera(); return chart_camera.to_world(screen)
func screen_position(world: Vector2) -> Vector2:
	_sync_camera(); return chart_camera.to_screen(world)
func world_size() -> Vector2:
	return sim.world_size() if sim!=null and sim.has_method("world_size") else Vector2(1600,960)
func observable_sites() -> Array:
	return sim.observable_sites() if sim.has_method("observable_sites") else sim.mission.objectives
# The same observable site targets used by picking must remain reachable
# beneath projected station handles. Fixed unseen sites are excluded here.
func objective_touch_rects(touch:float)->Array:
	_sync_camera();var result:Array=[]
	var radius=maxf(touch*.5,38*world_scale)
	for site in observable_sites():
		if sim.mission.id==8:continue
		if Rendezvous.replaces_site(sim,site) or Witness.replaces_site(sim,site) or Recipient.replaces_site(sim,site) or site.get("own_origin",false):continue
		result.append(Rect2(screen_position(site.pos)-Vector2.ONE*radius,Vector2.ONE*radius*2))
	result.append_array(Witness.touch_rects(self,sim,touch))
	result.append_array(Concealed.touch_rects(self,sim,touch))
	result.append_array(Recipient.touch_rects(self,sim,touch))
	result.append_array(preload("res://src/presentation/industrial_view.gd").touch_rects(self,sim,touch))
	return result
# Gather visible owners before resolving a tap; drawing order never picks a winner.
func contexts_at(point:Vector2,touch:float)->Array:
	var result=[]
	var candidates=[pick_context(point,touch),objective_context(point,touch),Wake.pick(self,sim,point,touch),Witness.pick(self,sim,point,touch)]
	for presenter in [Shelf,Recipient,Rendezvous]:
		for marker in presenter.markers(self,sim,touch):
			if marker.rect.has_point(point):candidates.append(marker.subject)
	for subject in Shelf.subject_rows(sim)+Concealed.subjects(sim):
		if point.distance_to(screen_position(subject.pos))<=maxf(touch*.5,35*world_scale):candidates.append(subject)
	var tender=Rendezvous.projection(sim)
	for key in ["control","hull"]:
		var data=tender[key]
		if not data.is_empty() and point.distance_to(screen_position(data.pos))<=maxf(touch*.5,(28 if key=="control" else 44)*world_scale):
			candidates.append({"kind":"objective","subkind":"berth_control" if key=="control" else "rendezvous_hull","name":"BERTH CONTROL" if key=="control" else "BERTHING HULL" if data.live else "LAST HULL FIX","pos":data.pos})
	var recipient=Recipient.status(sim)
	if not recipient.is_empty():
		for key in ["gate","recipient"]:
			if recipient[key].known and point.distance_to(screen_position(recipient[key].pos))<=maxf(touch*.32,25*world_scale):candidates.append(Recipient.subject(recipient[key],key))
	var sites=observable_sites()
	if Expedition.active(sim):
		for index in sites.size():
			var site=sites[index]
			if site.get("own_origin",false) and Expedition.transmission_badge(self,site,touch).has_point(point):candidates.append({"kind":"objective","subkind":"transmission","index":index,"name":"TRANSMISSION SECTOR","pos":site.pos})
		for corridor in sim.extraction_corridors():
			if point.distance_to(screen_position(corridor.pos))<=maxf(touch*.5,64*world_scale):candidates.append({"kind":"objective","subkind":"corridor","name":corridor.name,"pos":corridor.pos,"route":corridor.route,"available":corridor.available})
		if Expedition.entry(sim) and point.distance_to(screen_position(sim.mission.extraction))<=maxf(touch*.5,64*world_scale):candidates.append({"kind":"objective","subkind":"withdrawal","name":"INCOMPLETE WITHDRAWAL","pos":sim.mission.extraction})
	for marker in salvage_markers():
		if marker.rect.has_point(point):candidates.append({"kind":"salvage","item":marker.site.item,"name":marker.site.name.to_upper(),"pos":marker.site.pos})
	for target in preload("res://src/presentation/industrial_view.gd").targets(sim):
		if point.distance_to(screen_position(target.pos))<maxf(touch*.38,24.*world_scale):candidates.append(target)
	for id in sites.size():
		var site=sites[id]
		if sim.mission.id==8 or site.get("own_origin",false) or Rendezvous.replaces_site(sim,site) or Witness.replaces_site(sim,site) or Recipient.replaces_site(sim,site) or Wake.replaces_site(sim,site):continue
		if point.distance_to(screen_position(site.pos))<=maxf(touch*.5,38*world_scale):candidates.append({"kind":"objective","subkind":"actuator" if site.get("site_id","")=="witness_sluice" else "","index":id,"name":site.name,"pos":site.pos})
	for label in label_targets:
		if label.rect.has_point(point):candidates.append(label.context)
	if goal_marker.visible and not goal_marker.info.is_empty() and goal_marker.info.rect.has_point(point):
		var goal=goal_marker.info.target
		candidates.append(objective_context(screen_position(goal),touch))
	for id in craft_at(point,touch):candidates.append({"kind":"craft","unit":id,"pos":sim.units[id].pos})
	# UI review B6: a drawn observed contact is one more thing under the finger.
	var seen=contact_choice(point,touch)
	if not seen.is_empty():candidates.append(seen)
	for context in candidates:
		if context.is_empty() or context.kind in ["fleet","extraction"]:continue
		if context.get("subkind","").is_empty():context.erase("subkind")
		var station=WarningChain.station_subject(sim,context)
		if not station.is_empty():context=station
		if result.any(func(c):return c.kind==context.kind and c.get("unit",-1)==context.get("unit",-1) and c.get("index",-1)==context.get("index",-1) and c.get("subkind","")==context.get("subkind","") and c.get("seat","")==context.get("seat","") and c.get("site","")==context.get("site","") and c.get("station","")==context.get("station","") and c.get("target_id","")==context.get("target_id","") and c.get("item","")==context.get("item","") and c.get("route","")==context.get("route","") and c.pos==context.pos):continue
		result.append(context)
	return result
# WP-45: the plain extraction circle (an operation outside the expedition arc) and its label are one tap target;
# the tap sends the selected craft there (order_guard.tap_extraction). The label is found where it was placed.
func extraction_at(point:Vector2,touch:float)->bool:
	if sim==null or Expedition.active(sim):return false
	if point.distance_to(screen_position(sim.mission.extraction))<=maxf(touch*.5,64*world_scale):return true
	return label_targets.any(func(l):return l.context.kind=="extraction" and l.rect.has_point(point))
func information_at(point:Vector2)->bool:
	return world_label_rects.any(func(r):return r.has_point(point)) or contact_readout_rects().any(func(r):return r.has_point(point)) or (goal_marker.visible and not goal_marker.info.is_empty() and goal_marker.info.rect.has_point(point))
func pick_context(point:Vector2,touch:float) -> Dictionary:
	_sync_camera();var choices=[]
	var industrial=preload("res://src/presentation/industrial_view.gd").pick(self,sim,point,touch)
	if not industrial.is_empty():return industrial
	if sim.mission.has("glass_reach") and sim.mission.glass_reach.artifact.is_empty():
		var pos=sim.mission.glass_reach.work_pos
		if point.distance_to(screen_position(pos))<maxf(touch*.5,24*world_scale):
			# 119: a public machine whose work is CAMERA owns its own projection.
			var machine=_machine_at(pos)
			if machine>=0:
				var machine_site=observable_sites()[machine]
				return {"kind":"objective","index":machine,"name":machine_site.name,"pos":machine_site.pos}
			return {"kind":"objective","subkind":"glass_work","name":"REACH MACHINERY","pos":pos}
	for marker in salvage_markers():
		if marker.rect.has_point(point):return {"kind":"salvage","item":marker.site.item,"name":marker.site.name.to_upper(),"pos":marker.site.pos}
	var shelter=Shelf.pick(self,sim,point,touch,false)
	if not shelter.is_empty():return shelter
	var recipient=Recipient.pick(self,sim,point,touch,false)
	if not recipient.is_empty():return recipient
	var tender=Rendezvous.pick(self,sim,point,touch,false)
	if not tender.is_empty():return tender
	choices=craft_at(point,touch)
	# Keep an occupied ordinary object available for explicit recipient choice.
	if choices.any(func(id):return id!=sim.selected):
		var object=objective_context(point,touch)
		if not object.is_empty():return object
	if choices.size()>1:return {"kind":"fleet","pos":map_position(point)}
	if choices.size()==1:return {"kind":"craft","unit":choices[0],"pos":sim.units[choices[0]].pos}
	tender=Rendezvous.pick(self,sim,point,touch)
	if not tender.is_empty():return tender
	return objective_context(point,touch)
# Living craft whose real hit shape contains the point (shared with the
# 119 craft/object choice so both use the same touch geometry).
func craft_at(point:Vector2,touch:float)->Array:
	_sync_camera();var choices=[]
	for id in sim.units.size():
		var u=sim.units[id]
		if not u.alive:continue
		var local=(point-screen_position(u.pos)).rotated(-u.angle)
		var half=Vector2(66,18)*world_scale if id==0 else Vector2(18,8)*world_scale
		if Rect2(-half,half*2).grow(touch*.32).has_point(local):choices.append(id)
	return choices
# Reach work positions without local Reach actions coincide with a CAMERA machine.
func _machine_at(pos:Vector2)->int:
	if sim.mission.id in [15,18,19]:return -1
	var sites=observable_sites()
	for id in sites.size():
		if sites[id].has("glass_effect") and sites[id].pos.distance_to(pos)<1.:return id
	return -1
func objective_context(point:Vector2,touch:float)->Dictionary:
	var wake=Wake.pick(self,sim,point,touch)
	if not wake.is_empty():return wake
	var shelter=Shelf.pick(self,sim,point,touch)
	if not shelter.is_empty():return shelter
	var recipient=Recipient.pick(self,sim,point,touch)
	if not recipient.is_empty():return recipient
	var work=Concealed.pick(self,sim,point,touch)
	if not work.is_empty():return work
	var witness=Witness.pick(self,sim,point,touch)
	if not witness.is_empty():return witness
	# Fixed public sites share their marker's actual hit area with fleet rings.
	var sites=observable_sites()
	for id in sites.size():
		var site=sites[id]
		if sim.mission.id==8:continue
		if Rendezvous.replaces_site(sim,site) or Witness.replaces_site(sim,site) or Recipient.replaces_site(sim,site) or Wake.replaces_site(sim,site):continue
		if site.get("own_origin",false):continue
		if point.distance_to(screen_position(site.pos))<=maxf(touch*.5,38*world_scale):return {"kind":"objective","subkind":"actuator","index":id,"name":site.name,"pos":site.pos} if site.get("site_id","")=="witness_sluice" else {"kind":"objective","index":id,"name":site.name,"pos":site.pos}
	return Expedition.pick(self,sim,point,touch)
func salvage_markers()->Array:
	return preload("res://src/presentation/module_recovery_view.gd").markers(self,sim,instrument_height)
var tactical_overlay:=false
func inner_chart()->bool:
	return presenting_mission and LabelLayout.near_square(size)
func tactical_labels()->bool:
	return not inner_chart() or tactical_overlay or selected_contact>=0
func chart_width()->float:
	if inner_chart():
		var left:=optics_left_edge()
		return left if left>0. else size.x
	if command_dock_width>0:return size.x-command_dock_width-28.
	if not presenting_mission or sim==null or optical_feed==null or not optical_feed.viewfinder_visible(sim):return size.x
	return size.x-minf(size.x*.52,optical_feed.preferred_width())-28.
# The same geometry drives optical layout and the left-column card budgets.
func optics_left_edge()->float:
	if optical_feed==null or optical_feed.compact or optical_suppressed or not presenting_mission or sim==null or not sim.outcome.is_empty():return 0.
	if not optical_feed.is_visible_in_tree():return 0.
	return maxf(0.,size.x-minf(size.x*.52,optical_feed.preferred_width())-14.)
func chart_origin()->Vector2:
	return Vector2(command_dock_width+28.,0.) if command_dock_left and command_dock_width>0. else Vector2.ZERO
func stable_chart_rect()->Rect2:
	# The chart projects over the whole screen. The camera panel is an overlay: folded it is a small strip, open it lies over the
	# right part of the chart. Neither moves or rescales the chart (no camera jump when it opens or folds); labels and taps stay
	# off the panel through label_fit_rect, the blocked rects and optical_feed.blocks_point. Transient command docks and camera
	# availability never move the chart under a tap either (critic 14 Nov: the chart filled 55% of the inner screen).
	if presenting_mission and LabelLayout.near_square(size) and optical_feed!=null:
		var touch:float=optical_feed.touch_height
		var text_scale:float=preload("res://src/presentation/frontend/frontend_settings.gd").text_scale()
		var top:=LabelLayout.header_bottom(touch,text_scale)
		return Rect2(0.,top,maxf(1.,size.x),maxf(1.,LabelLayout.dock_top(size.y,touch,text_scale)-top))
	return Rect2(Vector2.ZERO,Vector2(maxf(1.,size.x),size.y))
func _sync_camera() -> void:
	var chart=stable_chart_rect()
	var lane:=(minf(size.x*.52,optical_feed.preferred_width()) if optical_feed!=null else size.x*.52)+28.
	var inner:=presenting_mission and LabelLayout.near_square(size)
	if inner and (optical_feed==null or not optical_feed.visible or optical_feed.compact or optical_suppressed):lane=0.
	# Gemini, 12 Dec 2026 (DIVE SCREEN LAYOUT: GEMINI BOTTOM DOCK): a closed viewfinder gives its lane back to the chart.
	if preload("res://src/simulation/balance_toggles.gd").choice("test_dive_layout")==2 and not (optical_feed!=null and optical_feed.is_visible_in_tree() and not optical_feed.compact):lane=0.
	chart_camera.follow_width=maxf(1.,size.x-lane);chart_camera.follow_reserve=lane
	# WP-129: a craft at the chart's bottom edge stays above the status strip. The reserve only grows within one dive, so a longer
	# message never moves the chart under a tap.
	if not is_same(_strip_sim,sim):_strip_sim=sim;_strip_reserve=0.
	# WP-141: while a panel is open the reserve holds, so opening one never moves the chart under the player's finger (it may grow again once the panel closes).
	if status_floor>0. and not panel_open:_strip_reserve=maxf(_strip_reserve,size.y-status_floor)
	chart_camera.follow_bottom=0. if inner else _strip_reserve
	chart_camera.fill_tactical=inner
	chart_camera.configure(chart.size,world_size(),chart.position)
	if chart_camera.mode=="follow" and sim!=null:chart_camera.follow(sim.units[sim.selected].pos)
	world_scale=chart_camera.scale;world_offset=chart_camera.offset
func focus_craft() -> void:
	if sim==null:return
	chart_camera.follow(sim.units[sim.selected].pos);_sync_camera();queue_redraw()
func zoom_at(factor: float,anchor: Vector2) -> void:
	_sync_camera(); chart_camera.zoom_at(factor,anchor); _sync_camera(); queue_redraw()
func pan_chart(delta: Vector2) -> void:
	_sync_camera(); chart_camera.pan(delta); _sync_camera(); queue_redraw()
func fit_chart() -> void:
	chart_camera.fit(); _sync_camera(); queue_redraw()
func _process(dt: float) -> void:
	phase+=dt; camera_flash=Palette.pulse(maxf(0,camera_flash-dt),minf(.08,maxf(0,camera_flash-dt)));_sync_camera()
	if sim!=null and presenting_mission:water_motion.step(sim,quality_tier) # Pat, 10 Dec 2026 ("Yes to all", side by side items 2, 6, 8a)
	if optical_feed!=null:
		optical_feed.sim=sim; var viewfinder:bool=not optical_suppressed and presenting_mission and sim!=null and sim.outcome.is_empty() and optical_feed.viewfinder_visible(sim)
		# A warning never opens the viewfinder by itself (a Siren coming into view makes it a subject); it waits, unless a shot is live.
		if viewfinder and warning_showing() and not optical_feed.visible and sim.capture_unit<0:viewfinder=false
		optical_feed.visible=viewfinder
		# Reserve an optical dock beside the chart, above the reflowing status.
		var width=minf(size.x*.52,optical_feed.preferred_width())
		# The panel clears only the threat cards and readouts above its own column (mission_hud.threat_rects), so a card
		# or readout elsewhere never moves it (it used to follow the whole threat stack and jumped about 30 px between
		# the OPEN tap and the SHUTTER tap). When a card above it leaves, the panel takes its room back: an earlier
		# latch kept it squeezed to a strip after a lock card with move buttons had gone (13 Nov).
		var top=instrument_top+4.
		var left_edge:float=size.x-width-14.
		if threat_rects_seen.is_empty():top=maxf(top,threat_bottom)
		for r in threat_rects_seen:
			if r.end.x>left_edge and r.position.x<size.x-14.:top=maxf(top,r.end.y+12.)
		var bottom:=stable_chart_rect().end.y if inner_chart() else size.y
		var height=minf(optical_feed.preferred_height(),maxf(1.,bottom-top-14.))
		if optical_feed.compact:
			top+=maxf(10.,optical_feed.touch_height*.24)
			height=maxf(optical_feed.touch_height,optical_feed.receiver_font_size+14.)+8.
			width=minf(width,optical_feed.compact_width())
		optical_feed.size=Vector2(width,height)
		optical_feed.position=Vector2(size.x-width-14.,top)
		planning_size=Vector2(chart_width(),status_floor if status_floor>0. else size.y)

	var visual_key=hash([world_scale,world_offset,size,presenting_mission,quality_tier,decoy_targeting,decoy_marker,knock_targeting,sim.selected if sim!=null else -1,selected_contact,card_rects,notice_rects,notice_loss_rect()])
	var changed=visual_key!=_quality_visual_key
	_quality_visual_key=visual_key
	var idle=not presenting_mission or sim==null or sim.paused
	var animated=camera_flash>0.0 or (optical_feed!=null and optical_feed.visible)
	if quality_gate.should_redraw(dt,idle,changed,animated,quality_gesture_active):queue_redraw()
func acoustic_rows() -> Array:
	return preload("res://src/presentation/acoustic_feedback.gd").rows(sim.acoustic_feedback()) if sim!=null else []
func contact_entries() -> Array:
	return preload("res://src/presentation/contact_feedback.gd").entries(sim.contacts,sim.elapsed,sim.units,sim.line_clear,sim.contact_target,sim.lock_seconds()) if sim!=null else []
func contact_readout_entries(entries=null) -> Array:
	if not tactical_labels():return []
	return unstated_entries(entries).filter(func(entry):return not warnings_in_hud or not (entry.urgent or (entry.fresh and ("REPORT" in entry.text or "STUNNED" in entry.text))))
func contact_readout_rects(listed=null) -> Array:
	var result: Array=[]
	if contacts_in_scroll:return result
	var top=maxf(instrument_top+10,contact_top)
	for entry in (listed if listed!=null else contact_readout_entries()):
		var width=ThemeDB.fallback_font.get_string_size(entry.text,HORIZONTAL_ALIGNMENT_LEFT,-1,feedback_font_size).x+20
		result.append(Rect2(12,top,minf(width,size.x-24),feedback_font_size+6))
		top+=feedback_font_size+8
	return result
# UI review B6: the observed contact nearest the point, within a touch radius of its drawn position, as a
# choice entry for the target list ({} when none). Only drawn (observed, not expired) contacts count.
func contact_choice(point:Vector2,touch:float)->Dictionary:
	if sim==null:return {}
	var best:={};var least:=INF
	for entry in contact_entries():
		var distance=screen_position(entry.pos).distance_to(point)
		if distance<=maxf(touch*.5,43*world_scale) and distance<least:least=distance;best={"kind":"contact","key":entry.key,"name":str(entry.text).get_slice(" · ",0),"pos":entry.pos}
	return best
func knock_visible_targets() -> Array:
	var targets=[]
	if not knock_targeting or sim==null:return targets
	for c in sim.knockdown_targets():
		var anchor=screen_position(c.pos)
		if Rect2(Vector2.ZERO,size).has_point(anchor):targets.append({"key":c.key,"tag":c.tag,"anchor":anchor})
	targets.sort_custom(func(a,b):return a.key<b.key)
	return targets
func knock_aim_targets() -> Array:
	var targets=knock_visible_targets()
	if targets.is_empty():return []
	var blocked=ui_blocked_rects.duplicate();blocked.append(Rect2(0,0,size.x,instrument_top))
	for box in contact_readout_rects():blocked.append(box.grow(4))
	if optical_feed!=null and optical_feed.visible:blocked.append(optical_feed.get_rect().grow(6))
	for u in sim.units:
		if u.alive:blocked.append(Rect2(screen_position(u.pos)-Vector2(85,45)*world_scale,Vector2(170,90)*world_scale).grow(6))
	for target in targets:blocked.append(Rect2(target.anchor-Vector2.ONE*90*world_scale,Vector2.ONE*180*world_scale).grow(6))
	for objective in observable_sites():
		var anchor=screen_position(objective.pos)
		blocked.append(Rect2(anchor-Vector2.ONE*43*world_scale,Vector2.ONE*86*world_scale).grow(4))
		if not objective.captured:
			var font=label_font(17);var width=ThemeDB.fallback_font.get_string_size(objective.name,HORIZONTAL_ALIGNMENT_LEFT,-1,font).x*world_scale
			blocked.append(Rect2(screen_position(objective.pos+Vector2(50,-5))-Vector2(0,font*world_scale),Vector2(width,font*world_scale+6)).grow(4))
	for u in sim.units:
		var previous=screen_position(u.pos)
		for node in u.route:
			var next=screen_position(node.pos)
			blocked.append(Rect2(Vector2(minf(previous.x,next.x),minf(previous.y,next.y)),Vector2(absf(next.x-previous.x),absf(next.y-previous.y))).grow(8));previous=next

	for entry in contact_entries():
		if not entry.urgent:continue
		var c=sim.contacts[entry.key];var aim=screen_position(sim.contact_target(c).pos);var anchor=screen_position(c.pos)
		blocked.append(Rect2(Vector2(minf(anchor.x,aim.x),minf(anchor.y,aim.y)),Vector2(absf(anchor.x-aim.x),absf(anchor.y-aim.y))).grow(8))
	return preload("res://src/presentation/torpedo_aim.gd").layout(targets,Rect2(Vector2.ONE*8,size-Vector2.ONE*16),knock_touch_size,blocked)
func knock_aim_key(point:Vector2) -> int:
	for aim in knock_aim_targets():
		if aim.rect.has_point(point):return aim.key
	var hits=[]
	for target in knock_visible_targets():
		if point.distance_to(target.anchor)<knock_touch_size/2:hits.append(target.key)
	# A broad phone hit area cannot infer intent between overlapping bodies.
	return hits[0] if hits.size()==1 else -1
func _depth_contours(extent: Vector2) -> Array:
	if extent==_contour_extent:return _contour_points
	var lines: Array=[]
	for n in int(ceil(extent.y/135.0)):
		var points=PackedVector2Array()
		for k in int(ceil(extent.x/38.0))+1:
			points.append(Vector2(k*38,80+n*135+sin(k*0.19+n)*32))
		lines.append(points)
	_contour_extent=extent;_contour_points=lines
	return lines
func _draw() -> void:
	world_label_rects.clear();label_targets.clear();_label_queue.clear();_lead_pending.clear();_label_open=false;_tag_rects=[];_screen_labels.clear();_siren_bodies.clear()
	if sim==null or ocean==null: return
	_sync_camera()
	_label_open=true;_prepare_screen_labels()
	draw_rect(Rect2(Vector2.ZERO,size),Color("050f17"))
	draw_set_transform(world_offset,0,Vector2.ONE*world_scale)
	var region=sim.world_size()
	var earned=EarnedChart.chart(sim)
	regional_style=RegionTable.style(sim.mission)
	draw_texture_rect_region(ocean,Rect2(Vector2.ZERO,region),Rect2(Vector2.ZERO,region/2.0),regional_style.get("water",Color.WHITE))
	RegionArt.atmosphere(self,regional_style,region,phase,quality_tier)
	# Cartographic graticule, subordinate to the physical water and stone.
	for x in range(0,int(region.x)+1,160):
		draw_line(Vector2(x,0),Vector2(x,region.y),Color(0.3,0.65,0.67,0.06),1)
	for y in range(0,int(region.y)+1,160):
		draw_line(Vector2(0,y),Vector2(region.x,y),Color(0.3,0.65,0.67,0.06),1)
	# Depth contours and abyssal fissures occupy the navigable seabed.
	for points in (_depth_contours(region) if earned.is_empty() else []):
		draw_polyline(points,Color(0.12,0.3,0.33,0.11),1.2)
	# Briefed environment only; no listener positions or hidden arrival paths.
	# Kept below stone, fog, craft and the foreground charging/beam warnings.
	if sim.mission.get("thermal_revision",0)==1 and sim.mission.id!=8:
		for front in sim.mission.thermal_fronts:
			var area:Rect2=front.area
			draw_rect(area,Color(0.22,0.54,0.7,0.07))
			draw_rect(area,Color(0.36,0.66,0.78,0.38),false,1.2/world_scale)
			_label(area.position+Vector2(120,106),str(sim.mission.get("photo_lane","COLD FRONT"))+" / "+sim.Thermal.BAND_NAMES[sim.Thermal.band(sim.mission)],Color(0.46,0.7,0.78,0.8),14)
	_draw_departure()
	# Own cached camera wash sits below stone and unknown-water fog. It does
	# not query photographic columns, hidden terrain, enemies or visibility.
	if ArtTable.enabled and earned.is_empty() and presenting_mission and sim.outcome.is_empty() and optical_feed!=null and optical_feed.visible and optical_feed.art_lamp_current(sim):
		Art.lamp_wash(self,optical_feed.art_lamp_pos,optical_feed.art_lamp_aim)
	# Bedrock and columnar basalt are original deterministic constructions.
	if earned.is_empty():
		for r in (sim.mission.get("depth_geometry",{}).get(sim.units[sim.selected].band,{}).get("rocks",sim.mission.rocks) if sim.mission.id!=8 else []): _rock(r)
	elif sim.mission.id==11:
		Confluence.draw_terrain(self,earned,world_scale,Rect2(-world_offset/world_scale,size/world_scale),regional_style)
		if sim.has_method("confluence_context"):
			var context=sim.confluence_context();context["surface_segments"]=earned.get("surface_segments",[])
			Confluence.draw_landmarks(self,context,world_scale)
	elif not regional_style.is_empty():RegionArt.chart_terrain(self,earned,world_scale,regional_style)
	else:EarnedChart.draw_terrain(self,earned,world_scale)
	FeatureViews.draw_ground(self)
	if ArtTable.enabled and not earned.is_empty() and presenting_mission and sim.outcome.is_empty() and optical_feed!=null and optical_feed.visible and optical_feed.art_lamp_current(sim):
		Art.lamp_guide(self,optical_feed.art_lamp_pos,optical_feed.art_lamp_aim,optical_feed.art_lamp_fov,optical_feed.art_lamp_range)
	if not presenting_mission or not sim.outcome.is_empty():
		_flush_labels()
		draw_set_transform(Vector2.ZERO)
		return
	for o in sim.mission.get("photo",{}).get("studies",[]):
		if o.captured:_siren_mark(o)
	for h in sim.mission.get("photo_hidden",[]):
		if h.has("lead") and not h.get("found",false):_lead_area({"pos":h.pos+h.lead.get("off",Vector2.ZERO),"lead_r":float(h.lead.get("r",200.0)),"name":str(h.lead.get("alias","UNKNOWN RETURN"))})
	var sites=observable_sites()
	for o in sites:
		if sim.mission.id==8:continue
		if o.get("own_origin",false):continue
		if o.has("siren"):continue
		if o.get("stage","")=="lead":_lead_area(o);continue
		if Wake.replaces_site(sim,o) or Rendezvous.replaces_site(sim,o) or WarningChain.replaces_site(sim,o) or Witness.replaces_site(sim,o) or Recipient.replaces_site(sim,o):continue
		if o.get("kind","")=="receiver":
			draw_arc(o.pos,26,0,TAU,40,Color("80bdb6"),2)
			draw_line(o.pos-Vector2(17,0),o.pos+Vector2(17,0),Color("80bdb6"),2)
			draw_line(o.pos-Vector2(0,17),o.pos+Vector2(0,17),Color("80bdb6"),2)
		else: _installation(o.pos,o.captured)
	if earned.is_empty() and sim.mission.has("factory_rect"):
		var mass:Rect2=sim.mission.factory_rect
		draw_rect(mass,Color("102630")); draw_rect(mass,Color("486268"),false,3)
		draw_set_transform(world_offset+mass.get_center()*world_scale,PI/2,Vector2.ONE*world_scale)
		draw_texture_rect(foundry,Rect2(-mass.size.y/2,-mass.size.x/2,mass.size.y,mass.size.x),false,Color(0.8,0.95,1))
		if ArtTable.enabled:Art.factory(self,Rect2(-mass.size.y/2,-mass.size.x/2,mass.size.y,mass.size.x),world_scale)
		draw_set_transform(world_offset,0,Vector2.ONE*world_scale)
	elif earned.is_empty() and sim.mission.has("array_rect"):
		_finale_array(sim.mission.array_rect)
	elif earned.is_empty() and sim.mission.id in [3,4]:
		draw_texture_rect(foundry,Rect2(1080,-100,540,360),false,Color(0.65,0.8,0.82,0.8))
		if ArtTable.enabled:Art.factory(self,Rect2(1080,-100,540,360),world_scale)
	# Intelligence marks are briefed coordinates, not live contact observations.
	for o in sites:
		if sim.mission.id==8:continue
		if o.get("own_origin",false) or o.has("siren") or o.get("stage","")=="lead":continue
		if Wake.replaces_site(sim,o) or Rendezvous.replaces_site(sim,o) or WarningChain.replaces_site(sim,o) or Witness.replaces_site(sim,o) or Recipient.replaces_site(sim,o):continue
		var c=CYAN if o.captured else Color("e1b66e")
		draw_arc(o.pos,43,0,TAU,40,Color(c,0.35),1.4)
		draw_line(o.pos+Vector2(-14,0),o.pos+Vector2(14,0),c,1)
		draw_line(o.pos+Vector2(0,-14),o.pos+Vector2(0,14),c,1)
		if not o.captured: _label(o.pos+Vector2(50,-5),"SLUICE CONTROL" if o.get("site_id","")=="witness_sluice" else o.name,c,17,{"kind":"objective","subkind":"actuator" if o.get("site_id","")=="witness_sluice" else "","index":sites.find(o),"name":o.name,"pos":o.pos})
	# Physical chart is retained. Unknown water, shadows, and contact memory remain separate.
	var low=Vector2i((-world_offset/world_scale)/float(FOG_CELL)).max(Vector2i.ZERO)
	var high=Vector2i((size-world_offset)/world_scale/float(FOG_CELL))+Vector2i.ONE
	high=high.min(Vector2i(region/float(FOG_CELL)))
	if earned.is_empty():_draw_fog(low,high,region)
	if not earned.is_empty():EarnedChart.draw_survey_edge(self,earned,world_scale) # WP-135
	water_motion.draw_snow(self,region,sim.elapsed,quality_tier) # Pat, 10 Dec 2026 ("Yes to all", side by side item 5): above the fog, below craft and labels
	FeatureViews.draw(self)
	# Sonar rays stop at actual cover, producing explicit acoustic shadows.
	if earned.is_empty() and sim.ping_time>0:
		var radius=(3.5-sim.ping_time)*210
		_trace_ping()
		for n in 180:
			var direction=Vector2.from_angle(n*TAU/180)
			var end=sim.ping_origin+direction*radius
			if radius<=_ping_reach[n]: draw_line(end-direction*6,end,Color(0.3,0.95,0.88,sim.ping_time/5),2)
	var ex=sim.mission.extraction
	if not Expedition.active(sim) or Expedition.entry(sim):
		draw_arc(ex,64,0,TAU,64,Color(CYAN,0.42),2)
		_label(ex+Vector2(-120 if ex.y>830 else -66,84 if ex.y>830 else 90),"WITHDRAWAL" if Expedition.entry(sim) else "EXTRACTION",CYAN,18,{} if Expedition.entry(sim) else {"kind":"extraction"})
	FeatureViews.draw_detail(self)
	_draw_observed_paths()
	_draw_findings()
	RuleOverlay.draw_chart(self,sim)
	Priced.draw_chart(self,sim)
	ThreatRead.draw_world(self,sim)
	# Own open-water estimate only; deliberately does not sample hidden terrain or
	# listeners. Dotted amber radius is subordinate to later foreground beam cues.
	if sim.mission.get("acoustic_revision",0)==1:
		var own=sim.units[sim.selected]
		var radius=sim.motion_radius(sim.selected)
		if own.alive and radius>8:
			for n in 48:
				var a=float(n)/48*TAU
				draw_arc(own.pos,radius,a,a+TAU/96,3,Color(0.9,0.65,0.3,0.42),1.4)
	# Own deployment reach only; terrain remains authoritative on an actual tap.
	if decoy_targeting and sim.units[sim.selected].alive:
		draw_arc(sim.units[sim.selected].pos,sim.DECOY_RANGE,0,TAU,64,Color(0.82,0.69,0.4,0.8),1.8/world_scale)
		# WP-148: the working drop point, drawn large (a tap on or near it drops the decoy there).
		if decoy_marker!=Vector2.INF:
			var warn=Palette.color("warning",Color("ffb18b"));var r=30.0/world_scale
			draw_line(sim.units[sim.selected].pos,decoy_marker,Color(warn,.55),2.0/world_scale)
			draw_circle(decoy_marker,r,Color(0.08,0.04,0.06,.8))
			draw_arc(decoy_marker,r,0,TAU,40,warn,4.0/world_scale,true)
			draw_arc(decoy_marker,r*.45,0,TAU,24,warn,3.0/world_scale,true)
			draw_line(decoy_marker-Vector2(r*1.4,0),decoy_marker+Vector2(r*1.4,0),warn,2.0/world_scale)
			draw_line(decoy_marker-Vector2(0,r*1.4),decoy_marker+Vector2(0,r*1.4),warn,2.0/world_scale)
	# Pat, 10 Dec 2026 ("Yes to all", side by side items 2 and 6): the wake and stern bubbles sit under every hull and route.
	water_motion.draw_wakes(self,sim)
	water_motion.draw_bubbles(self,sim)
	for i in sim.units.size():
		var u=sim.units[i]
		if not u.alive: continue
		if not earned.is_empty():Palette.course(self,EarnedChart.segments(sim,i),world_scale,i==sim.selected)
		if not u.route.is_empty():
			if i==sim.selected:HullBand.draw_world(self,sim,i)
			var last=u.pos
			for n in u.route.size():
				var dest=u.route[n]
				if earned.is_empty():_dash(last,dest.pos,Palette.chart_color("route",Color(CYAN,0.75 if i==sim.selected else 0.22)),Palette.stroke(2))
				if dest.stop:
					draw_arc(dest.pos,10,0,TAU,24,Palette.chart_color("route",CYAN),Palette.stroke(2)); draw_circle(dest.pos,3,Palette.chart_color("route",CYAN))
				last=dest.pos
			ReleaseControls.draw_legs(self,sim,i,world_scale)
			# WP-106: a route the craft is not following says why, on the line itself (critic A: a kept route looked set for 25 s).
			var kept:String=RouteNotes.tag(sim,i)
			if not kept.is_empty():_label(u.pos.lerp(u.route[0].pos,.5)+Vector2(0,-16),kept,Palette.chart_color("route",CYAN),15)
		_craft(u,i)
	if sim.mission.has("glass_reach") and sim.mission.glass_reach.artifact.is_empty():
		var at=sim.mission.glass_reach.work_pos
		draw_rect(Rect2(at-Vector2.ONE*20,Vector2.ONE*40),Color("d8c591"),false,2./world_scale)
		draw_line(at-Vector2(30,0),at+Vector2(30,0),Color("d8c591"),1.5/world_scale)
	FeatureViews.draw_activity(self)
	# Every label queued so far is placed in priority order and drawn now, below the aim callouts and the contacts.
	_flush_labels()
	# Only own launcher range and legitimately cached targets; beams draw afterward.
	if knock_targeting and sim.selected==0 and sim.units[0].alive:
		draw_arc(sim.units[0].pos,sim.KNOCK_RANGE,0,TAU,64,Color(0.7,0.85,0.8,0.5),1.5/world_scale)
		for c in knock_visible_targets():
			draw_arc(map_position(c.anchor),maxf(24,feedback_font_size*1.2/world_scale),0,TAU,32,Color("a7c7c3"),1.5/world_scale)
		# Own aim controls are below all observed Sirens/beams in the draw order.
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		for aim in knock_aim_targets():
			var box:Rect2=aim.rect;var center=box.get_center()
			draw_line(aim.anchor,aim.anchor.clamp(box.position,box.end),Color(0.65,0.78,0.76,0.65),1.5)
			draw_circle(aim.anchor,3,Color("a7c7c3"))
			draw_rect(box,Color(0.035,0.09,0.11,0.98));draw_rect(box,Color("a7c7c3"),false,1.5)
			var line_height=feedback_font_size+4
			for i in 2:
				var text=aim.tag if i==0 else "FIRE"
				var width=ThemeDB.fallback_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,feedback_font_size).x
				draw_string(ThemeDB.fallback_font,Vector2(center.x-width/2,center.y-line_height+ThemeDB.fallback_font.get_ascent(feedback_font_size)+i*line_height),text,HORIZONTAL_ALIGNMENT_LEFT,-1,feedback_font_size,Color("c4ded8"))
		draw_set_transform(world_offset,0,Vector2.ONE*world_scale)
	for projectile in sim.projectiles:
		var heading=Vector2.from_angle(projectile.angle)
		draw_line(projectile.pos-heading*17,projectile.pos+heading*5,Color("a7c7c3"),3/world_scale)
		draw_circle(projectile.pos+heading*5,2.2/world_scale,Color("ddede2"))
	Palette.received_bearings(self,sim)
	var observed=contact_entries()
	for entry in observed:
		Palette.marker(self,entry.pos,72./world_scale,"threat",2./world_scale)
		if Palette.high_contrast():draw_arc(entry.pos,68./world_scale,0,TAU,64,Color.WHITE,3./world_scale)
		var c=sim.contacts[entry.key]; var fresh=entry.fresh
		var aim=float(c.angle)
		var observed_target=sim.contact_target(c)
		if fresh and c.lock>0 and not observed_target.is_empty(): aim=c.pos.angle_to_point(observed_target.pos)
		_siren(c.pos,aim,fresh,preload("res://src/simulation/contact_identity.gd").contact_type(c),maxf(0,float(c.get("pin_time",0))-(sim.elapsed-c.time)) if fresh else 0.0,int(entry.key))
		if fresh and c.lock>0:
			if not observed_target.is_empty() and observed_target.alive and sim.line_clear(c.pos,observed_target.pos):
				var target:Vector2=observed_target.pos
				var origin:Vector2=c.pos+Vector2.from_angle(aim)*62
				if c.lock>=sim.lock_seconds():
					draw_line(origin,target,Color(1,0.22,0.09,0.23),10)
					draw_line(origin,target,Palette.chart_color("warning",Color("ff8a59")),3.5); draw_line(origin,target,Color("ffedc5"),1.2)
					draw_arc(target,17+Palette.pulse(sin(phase*18)*5,0.),0,TAU,24,Palette.chart_color("warning",Color("ffbc83")),2)
				else: _dash(origin,target,Palette.chart_color("warning",Color(1,0.37,0.24,0.32)),1.5)
			draw_arc(c.pos,58,-PI/2,-PI/2+TAU*minf(1,c.lock/sim.lock_seconds()),40,Palette.chart_color("warning",Color("fa7969")),3)
	var acoustic=sim.acoustic_feedback()
	for n in acoustic.responses:
		if n.label=="FACTORY RESPONSE":
			draw_arc(n.pos,60+fmod(sim.mission.get("response_time",0.0)*100,350),0,TAU,64,Color(0.95,0.66,0.32,0.6),3)
			_label(sim.mission.factory_rect.position+Vector2(16,520),"CARRIER · CRADLE",Color("e1b66e"),16)
	for n in acoustic.pulses:
		if n.label==Names.NOISE_DECOY:
			draw_arc(n.pos,29,0,TAU,40,Color("675b43"),2)
			draw_arc(n.pos,29,-PI/2,-PI/2+TAU*clampf(n.time/15.0,0,1),40,Color("e1b66e"),3)
			draw_circle(n.pos,4,Color("e1b66e"))
	# Legacy foreground sediment remains exact with regional presentation off.
	# Regional particulate is below terrain/masks and cannot veil contact warnings.
	for i in (70 if regional_style.is_empty() else 0):
		var p=Vector2(fmod(i*241.17+Palette.motion_phase(phase)*2,region.x),fmod(i*137.3+Palette.motion_phase(phase)*0.7,region.y))
		draw_circle(p,0.7+float(i%3)*0.35,Color(0.48,0.7,0.7,0.022 if Palette.high_contrast() else 0.11))
	draw_rect(Rect2(Vector2.ZERO,region),Color(0.3,0.7,0.7,0.19),false,2)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	_draw_pressure_overlay()
	_draw_local_current()
	FeatureViews.draw_screen(self)
	ThreatRead.draw_screen(self,sim)
	if tactical_labels():ReleaseControls.draw_reason(self,sim)
	# Screen-sized tags and timers were seated before world labels. Paint the
	# exact reserved rectangles, with a short leader if a tag was displaced.
	for label in _screen_labels:
		var plate:Rect2=label.plate
		if plate.get_center().distance_to(label.origin)>feedback_font_size*2.5:
			draw_line(label.origin,label.origin.clamp(plate.position,plate.end),Color(label.ink,.45),1.5,true)
		draw_rect(plate,Color(0.025,0.06,0.075,0.94))
		draw_string(ThemeDB.fallback_font,plate.position+Vector2(4,4+ThemeDB.fallback_font.get_ascent(feedback_font_size)),label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,feedback_font_size,label.ink)
	for entry in observed:
		if entry.key==selected_contact:_selection_bracket(chart_camera.to_screen(entry.pos),Palette.chart_color("threat",Color("ed8e79") if entry.fresh else Color("b09a94")))
	var listed=contact_readout_entries(observed)
	var readout=contact_readout_rects(listed)
	for i in readout.size():
		var entry=listed[i];var box=readout[i]
		draw_rect(box,Color(0.04,0.07,0.09,0.94))
		draw_string(ThemeDB.fallback_font,box.position+Vector2(8,feedback_font_size),entry.text,HORIZONTAL_ALIGNMENT_LEFT,-1,feedback_font_size,Palette.chart_color("warning" if entry.urgent else "threat",Color("ffac8c") if entry.urgent else Color("ed8e79") if entry.fresh else Color("b09a94")))

# UI review B6: four corner brackets round the contact whose card is open (screen space).
func _selection_bracket(at:Vector2,colour:Color)->void:
	var half:=maxf(44.,feedback_font_size*3.);var arm:=half*.4;var width:=Palette.stroke(2.5)
	for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		var tip=at+corner*half
		draw_polyline(PackedVector2Array([tip-Vector2(corner.x*arm,0),tip,tip-Vector2(0,corner.y*arm)]),Color("07131b"),width+3.)
		draw_polyline(PackedVector2Array([tip-Vector2(corner.x*arm,0),tip,tip-Vector2(0,corner.y*arm)]),colour,width)
# UI review C10: the on-screen rectangle of each observed contact's short tag (drawn after the world pass).
func _contact_tag_rects()->Array:
	return _tag_rects.duplicate()

func siren_body_rects()->Array:
	return _siren_bodies.duplicate()

func _prepare_screen_labels()->void:
	if sim==null:return
	var observed=contact_entries()
	for entry in observed:
		var at:=chart_camera.to_screen(Vector2(entry.pos))
		var half:=Vector2.ONE*clampf(38.*world_scale,14.,42.)
		_siren_bodies.append(Rect2(at-half,half*2.))
	var blocked:=ui_blocked_rects+ship_instrument_rects()+own_craft_rects()+card_blocked_rects()+_siren_bodies+goal_avoid_rects
	if optical_feed!=null and optical_feed.is_visible_in_tree():blocked.append(optical_feed.get_rect())
	if goal_marker!=null and goal_marker.visible and goal_marker.info.has("rect"):blocked.append(Rect2(goal_marker.info.rect))
	if inner_chart():
		for row in ThreatRead.lock_rows(sim):
			var from:=chart_camera.to_screen(Vector2(sim.units[row.craft].pos))
			var to:=chart_camera.to_screen(Vector2(row.siren_pos))
			var between:=from.lerp(to,.4)
			_queue_screen_plate(between,"%.1fs"%row.remaining,Color("ffb18b"),blocked)
	for entry in observed:
		var word:=str(entry.name) if tactical_labels() else "S%d"%(int(entry.key)+1)
		_queue_screen_plate(chart_camera.to_screen(Vector2(entry.pos)),word,Color("ed8e79") if entry.fresh else Color("b09a94"),blocked)
	for pulse in sim.acoustic_feedback().pulses if tactical_labels() else []:
		if pulse.label==Names.NOISE_DECOY:
			_queue_screen_plate(chart_camera.to_screen(Vector2(pulse.pos)),"%ds"%ceili(pulse.time),Color("e1b66e"),blocked)

func _queue_screen_plate(origin:Vector2,text:String,ink:Color,blocked:Array)->void:
	if not stable_chart_rect().grow(48.).has_point(origin):return
	var extent:=ThemeDB.fallback_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,feedback_font_size)+Vector2(8,8)
	var at:=origin+Vector2(12,-extent.y-14)
	var plate:=LabelLayout.seat(at,extent,label_fit_rect(),blocked)
	if not plate.has_area():return
	_tag_rects.append(plate);blocked.append(plate)
	_screen_labels.append({"origin":origin,"text":text,"plate":plate,"ink":ink})
# A Siren study keeps only where it was last photographed, never where it is.
func _siren_mark(o:Dictionary)->void:
	var c=Palette.chart_color("evidence",Color(0.9,0.42,0.34,0.7))
	Palette.marker(self,o.pos,22.,"evidence")
	draw_polyline(PackedVector2Array([o.pos+Vector2(0,-16),o.pos+Vector2(14,0),o.pos+Vector2(0,16),o.pos+Vector2(-14,0),o.pos+Vector2(0,-16)]),c,1.6)
	_label(o.pos+Vector2(22,20),"%s · LAST PHOTOGRAPHED"%o.name,c,14)
# An unresolved lead: an area from an earlier return, never an exact position or a name.
func _lead_area(o:Dictionary)->void:
	var c=Palette.chart_color("evidence",Color(0.92,0.74,0.42,0.75));var r:float=float(o.get("lead_r",150.0))
	Palette.marker(self,o.pos,r,"evidence",2./world_scale)
	var n:int=28
	for k in n:
		if k%2==0:draw_arc(o.pos,r,TAU*k/n,TAU*(k+1)/n,6,c,2.0/world_scale)
	for k in 4:draw_line(o.pos+Vector2.from_angle(k*PI/2)*6,o.pos+Vector2.from_angle(k*PI/2)*16,Color(c,0.7),1.2/world_scale)
	var from:Vector2=sim.units[sim.selected].pos
	# The label waits for _flush_labels, which merges areas of one name at nearly one bearing into a single label.
	_lead_pending.append({"pos":o.pos+Vector2(r*0.72,-r*0.72),"name":str(o.name),"color":c,"bearing":preload("res://src/presentation/compass.gd").degrees(o.pos-from)})
# Observations the player resolved on film, and marks cut from earlier film.
const FINDING_COLORS={"loop":Color(0.95,0.6,0.35),"gap":Color(0.5,0.95,0.6),"post":Color(0.95,0.4,0.35),"route":Color(0.5,0.9,0.85),"cycle":Color(0.95,0.8,0.4),"person":Color(0.9,0.95,0.7),"hazard":Color(0.95,0.5,0.3),"weak":Color(0.95,0.8,0.4),"lane":Color(1.0,0.6,0.3)}
func _draw_findings()->void:
	var list:Array=[]
	list.append_array(sim.mission.get("photo",{}).get("findings",[]))
	list.append_array(sim.mission.get("photo_marks",[]))
	for f in list:
		var kind:String=str(f.kind)
		if not FINDING_COLORS.has(kind):continue
		var c:Color=Palette.chart_color("evidence",FINDING_COLORS[kind]);var w:float=Palette.stroke(1.8)/world_scale;var label:String=str(f.get("label",f.text))
		var at:Vector2=Vector2.ZERO
		if f.has("pos"):at=Vector2(float(f.pos[0]),float(f.pos[1]))
		if f.has("pts") and f.pts.size()>=2:
			var pts:=PackedVector2Array()
			for p in f.pts:pts.append(Vector2(float(p[0]),float(p[1])))
			if kind=="route":c=Palette.chart_color("evidence",UiStyle.INTEL_ROUTE_INK)  # WP-118: intel about a way through, never an order: lilac short dots, no arrow
			for n in pts.size()-1:draw_dashed_line(pts[n],pts[n+1],Color(c,0.8 if kind=="route" else 0.85),w*(.6 if kind=="route" else 1.),(3.0 if kind=="route" else 7.0 if kind=="loop" else 14.0)/world_scale)
			if kind=="route":
				# WP-118: no arrow tip (it read as a heading to follow); the line says what it is instead
				_label(pts[0].lerp(pts[1],.5)+Vector2(10,-8),Words.TEXT.intel_route%label.get_slice(" · ",0),c,15)
				continue
			_label(pts[0]+Vector2(10,-8),label,c,15)
			continue
		match kind:
			"gap":
				draw_arc(at,float(f.get("r",90.0)),0,TAU,40,Color(c,0.55),w)
				draw_line(at+Vector2(-12,0),at+Vector2(12,0),c,w);draw_line(at+Vector2(0,-12),at+Vector2(0,12),c,w)
			"post":
				if f.has("r"):draw_arc(at,float(f.r),0,TAU,48,Color(c,0.45),w)
				draw_rect(Rect2(at-Vector2(9,9),Vector2(18,18)),Color(c,0.85),false,w)
			"cycle":
				var period:float=float(f.get("period",30.0));var open:float=float(f.get("open",7.0))
				var t:float=fposmod(sim.elapsed+float(f.get("phase",0.0)),period)
				label="%s · %s"%[label,"OPEN %.0fs" % (open-t) if t<open else "OPENS IN %.0fs"%(period-t)]
				draw_arc(at,40.0,0,TAU,28,Color(c,0.5),w);draw_arc(at,40.0,-PI/2,-PI/2+TAU*t/period,28,c,w*1.6)
			"person":
				draw_circle(at+Vector2(0,-9),4.0/world_scale*world_scale,c);draw_line(at+Vector2(0,-4),at+Vector2(0,10),c,w);draw_line(at+Vector2(-7,2),at+Vector2(7,2),c,w)
				draw_arc(at,22.0,0,TAU,24,Color(c,0.4),w)
			"hazard":
				draw_colored_polygon(PackedVector2Array([at+Vector2(0,-16),at+Vector2(15,12),at+Vector2(-15,12)]),Color(c,0.28))
				draw_polyline(PackedVector2Array([at+Vector2(0,-16),at+Vector2(15,12),at+Vector2(-15,12),at+Vector2(0,-16)]),c,w)
				if f.has("r"):draw_arc(at,float(f.r),0,TAU,40,Color(c,0.35),w)
			"weak":
				draw_line(at+Vector2(-11,-11),at+Vector2(11,11),c,w*1.4);draw_line(at+Vector2(-11,11),at+Vector2(11,-11),c,w*1.4)
			"lane":
				if f.has("rect"):
					var r:=Rect2(float(f.rect[0]),float(f.rect[1]),float(f.rect[2]),float(f.rect[3]))
					draw_rect(r,Color(c,0.07));draw_rect(r,Color(c,0.6),false,w)
					at=r.position+Vector2(r.size.x*0.5,12)
		_label(at+Vector2(16,-10),label,c,15)
# Paths the player actually photographed a Siren following; stale by definition.
func _draw_observed_paths()->void:
	for path in sim.mission.get("photo",{}).get("paths",[]):
		var points=PackedVector2Array()
		for p in path.pts:points.append(Vector2(p[0],p[1]))
		if points.size()<2:continue
		for n in points.size()-1:draw_dashed_line(points[n],points[n+1],Color(0.9,0.55,0.35,0.7),2.0/world_scale,6.0/world_scale)
		_label(points[-1]+Vector2(10,24),"OBSERVED PATH · S%d"%(int(path.siren)+1),Color(0.9,0.62,0.45,0.9),14)
func _draw_pressure_overlay()->void:
	var pressure=sim.recon_feedback()
	var threat=float(pressure.threat)
	if threat<.1:return
	var pulse=Palette.pulse(.75+.25*sin(sim.elapsed*7),.75)
	var color=Palette.color("threat",Color("e26a50") if threat>=.75 else Color("cb9959"))
	for edge in 8:
		var thickness=float(8-edge)*5
		var alpha=threat*pulse*.018*(1.0-float(edge)/10)
		var tint=Color(color,alpha)
		draw_rect(Rect2(0,0,size.x,thickness),tint)
		draw_rect(Rect2(0,size.y-thickness,size.x,thickness),tint)
		draw_rect(Rect2(0,0,thickness,size.y),tint)
		draw_rect(Rect2(size.x-thickness,0,thickness,size.y),tint)
func _draw_local_current()->void:
	if not sim.has_method("current_feedback"):return
	for reading in sim.current_feedback():
		if reading.unit!=sim.selected or reading.flow.length()<.1:continue
		var anchor=screen_position(reading.pos)+Vector2(0,70)
		var direction:Vector2=reading.flow.normalized()
		var tip=anchor+direction*clampf(reading.flow.length()*2,12,60)
		draw_line(anchor,tip,Color("81c7b8"),2)
		draw_line(tip,tip-direction.rotated(.5)*10,Color("81c7b8"),2)
		draw_line(tip,tip-direction.rotated(-.5)*10,Color("81c7b8"),2)
		draw_string(ThemeDB.fallback_font,anchor+Vector2(12,18),"FLOW %.0f · ENGINE %.0f"%[reading.flow.length(),reading.effort],HORIZONTAL_ALIGNMENT_LEFT,-1,feedback_font_size,Color("a1d8cc"))

func ship_instrument_layout() -> Array:
	if fleet_instruments==null:return []
	return fleet_instruments.readouts.map(func(reading):return {"text":reading.text,"rect":reading.rect})
func ship_instrument_rects() -> Array:
	return ship_instrument_layout().map(func(reading):return reading.rect) if fleet_instruments!=null and fleet_instruments.visible else []
func _finale_array(mass: Rect2) -> void:
	draw_rect(mass,Color("142930")); draw_texture_rect(basalt,mass,false,Color(0.45,0.58,0.6))
	draw_rect(mass,Color("627a7d"),false,3)
	for n in 8:
		var x=mass.position.x+22+n*35
		draw_rect(Rect2(x,mass.position.y+8,16,mass.size.y-16),Color("203c43"))
		draw_line(Vector2(x,mass.position.y+8),Vector2(x,mass.end.y-8),Color("6a8082"),2)
	var mouth=mass.position+Vector2(mass.size.x*0.5,mass.size.y-18)
	for n in 5:
		draw_arc(mouth,35+n*24,PI,TAU,40,Color("72a3a4") if n%2==0 else Color("31474e"),7)
	for n in 7:
		var a=PI+float(n)/6*PI
		draw_line(mouth+Vector2.from_angle(a)*35,mouth+Vector2.from_angle(a)*132,Color("b39363"),3)
	if sim.mission.objectives[1].captured:
		_dash(Vector2(1410,720),Vector2(1250,880),Color("80bdb6"),3)
		draw_line(Vector2(1250,880),Vector2(1256,850),Color("80bdb6"),3)
		draw_line(Vector2(1250,880),Vector2(1280,873),Color("80bdb6"),3)
func _rock(r) -> void:
	var poly=sim.rock_polygon(r)
	var origin:Vector2=r.position if r is Rect2 else poly[0]
	if r is PackedVector2Array:
		for p in poly:origin=Vector2(minf(origin.x,p.x),minf(origin.y,p.y))
	var edge:Color=Color(regional_style.edge,.55) if not regional_style.is_empty() else RockPainter.EDGE
	RockPainter.rock(self,poly,origin,basalt,regional_style.get("stone",RockPainter.STONE),regional_style.get("water",RockPainter.TINT),edge,Palette.stroke(2))
func _installation(p: Vector2,recorded: bool) -> void:
	if ArtTable.enabled:
		draw_set_transform(world_offset+p*world_scale,0,Vector2.ONE*world_scale)
		Art.installation(self,recorded)
		draw_set_transform(world_offset,0,Vector2.ONE*world_scale)
		return
	var rect=Rect2(p-Vector2(38,72),Vector2(76,108))
	draw_rect(Rect2(rect.position+Vector2(14,18),rect.size),Color(0.0,0.02,0.03,0.8))
	draw_rect(rect,Color("1c343b")); draw_rect(rect,Color("476269"),false,2)
	for x in [-26,-8,10,28]:
		draw_rect(Rect2(p+Vector2(x,-64),Vector2(9,90)),Color("10242d"))
		draw_line(p+Vector2(x+3,-58),p+Vector2(x+3,16),Color("49b5b6") if x<0 else Color("ac8050"),2)
	for y in [-48,-18,12]:
		draw_line(p+Vector2(-37,y),p+Vector2(37,y),Color("4a6268"),3)
	draw_circle(p+Vector2(0,-32),17,Color("061920"))
	draw_arc(p+Vector2(0,-32),13,0,TAU,32,Color("6ae4d5") if recorded else Color("ce9b53"),2)
func _craft(u: Dictionary,index: int) -> void:
	var p:Vector2=u.pos
	if Palette.high_contrast():draw_arc(p,76. if index==0 else 28.,0,TAU,64,Color.WHITE,3./world_scale)
	if index==sim.selected:
		draw_line(p+Vector2(-55,-38),p+Vector2(-42,-38),CYAN,2)
		draw_line(p+Vector2(-55,-38),p+Vector2(-55,-25),CYAN,2)
		# 119: persistent selected-craft ring, outside the high-contrast outline.
		draw_arc(p,84. if index==0 else 36.,0,TAU,48,Color(CYAN,.85),maxf(2.,3./world_scale))
	# Pat, 10 Dec 2026 ("Yes to all", side by side item 8a): drones sway slowly (drawing only; Quietus and hit areas keep u.angle).
	draw_set_transform(world_offset+p*world_scale,u.angle+water_motion.craft_sway(sim,index),Vector2.ONE*world_scale)
	if ArtTable.enabled:
		var fittings:Dictionary=sim.mission.get("launch_equipment",{})
		var frame=str(fittings.get("hull","standard")) if index==0 else str(fittings.get("chassis_a" if index==1 else "chassis_b","standard"))
		Art.craft(self,index,frame)
		water_motion.draw_screw(self,sim,index) # Pat, 10 Dec 2026 ("Yes to all", side by side item 6): screw turns with engine speed
	elif index==0:
		draw_texture_rect_region(quietus,Rect2(-66,-17,132,34),Rect2(60,145,1940,390))
		if u.vel.length()>8:
			for n in 3: draw_line(Vector2(-69-n*10,-3-n),Vector2(-75-n*13,-3-n),Color(0.4,0.75,0.75,0.14),2)
	else:
		draw_style_box(_hull_style(),Rect2(-18,-5,36,10))
		draw_line(Vector2(-9,-6),Vector2(-9,6),Color("b69251"),3)
		draw_line(Vector2(9,-5),Vector2(9,5),Color("8a9b9d"),1)
		draw_circle(Vector2(18,0),3,Color("7edfe4")); draw_line(Vector2(-20,-9),Vector2(-16,9),Color("506e77"),2)
	# Pat, 10 Dec 2026 ("Yes to all", side by side item 6): the static streaks are kept behind WaterMotion.LEGACY_STERN_STREAKS;
	# the fading wake (water_motion.draw_wakes) replaces them.
	if WaterMotion.LEGACY_STERN_STREAKS and ArtTable.enabled and index==0 and u.vel.length()>8:
		for n in 3:draw_line(Vector2(-69-n*10,-3-n),Vector2(-75-n*13,-3-n),Color(0.4,0.75,0.75,0.14),2)
	FeatureViews.draw_carried(self,index)
	draw_set_transform(world_offset,0,Vector2.ONE*world_scale)
	if index==0 and index==sim.selected:
		var heading=selected_heading_marker()
		if not heading.is_empty():
			draw_polyline(heading,INK,feedback_font_size*0.27/world_scale,true)
			draw_polyline(heading,Color("a7c7c3"),feedback_font_size*0.15/world_scale,true)
	var label_y=63 if index==0 else 45
	if (world_offset+p*world_scale).y+label_y*world_scale>size.y-8: label_y=-36
	if index!=sim.selected and (fleet_instruments==null or not fleet_instruments.is_visible_in_tree()):_label(p+Vector2(-8,label_y),Names.UNIT_LETTERS[index],Color("7e9da4"),18)
func selected_heading_marker() -> PackedVector2Array:
	if sim==null or sim.selected!=0 or sim.units.is_empty(): return PackedVector2Array()
	var u=sim.units[sim.selected]
	if not u.alive or not sim.outcome.is_empty(): return PackedVector2Array()
	var scale=maxf(world_scale,0.001)
	var length=float(feedback_font_size)/scale
	var direction=Vector2.from_angle(u.angle)
	var bow:Vector2=u.pos+direction*(66.0+length*0.55)
	var side=direction.orthogonal()*length*0.36
	return PackedVector2Array([bow+side,bow+direction*length,bow-side])
func _hull_style() -> StyleBoxFlat:
	var style=StyleBoxFlat.new(); style.bg_color=Color("263841"); style.border_color=Color("627780"); style.set_border_width_all(1); style.set_corner_radius_all(7); return style
func _siren(p: Vector2,angle: float,fresh: bool,role: String=Names.ROLE_PATROLLER,pin_time: float=0.0,idle_seed: int=0) -> void:
	var depth=1.0
	if pin_time>0: depth=1.0-0.58*minf(clampf((8.0-pin_time)/0.8,0,1),clampf(pin_time/0.8,0,1))
	# Pat, 10 Dec 2026 ("Yes to all", side by side item 8a): a slow idle sway and breath on fresh silhouettes, the same in
	# every state (no tell). The swimming Hunter has its own motion. Drawing only; behaviour, speed and detection are untouched.
	var swimming:bool=role==Names.ROLE_HUNTER and WaterMotion.SWIMMING_HUNTER
	var idle:Vector3=water_motion.siren_idle(sim.elapsed,idle_seed) if fresh and not swimming else Vector3(0,1,1)
	draw_set_transform(world_offset+p*world_scale,angle+idle.x,Vector2(idle.y,idle.z)*world_scale*depth)
	if fresh:
		# The same original biological material has distinct station/response profiles.
		var body=Rect2(-67,-40,134,80)
		if role==Names.ROLE_SWEEPER: body=Rect2(-70,-50,140,100)
		if role==Names.ROLE_SENTINEL: body=Rect2(-58,-53,116,106)
		var shade=Color(lerpf(0.25,1.0,depth),lerpf(0.44,1.0,depth),lerpf(0.55,1.0,depth),lerpf(0.45,1.0,depth))
		if role==Names.ROLE_BUOY:
			draw_line(Vector2(0,-36),Vector2(0,48),Color("d5b77c"),4.)
			draw_circle(Vector2.ZERO,20,Color("193a40"));draw_arc(Vector2.ZERO,22,0,TAU,24,Color("d5b77c"),3.)
		elif role==Names.ROLE_RELAY:
			draw_colored_polygon(PackedVector2Array([Vector2(0,-35),Vector2(23,0),Vector2(0,35),Vector2(-23,0)]),Color("578c99"))
			for side in [-1,1]:draw_line(Vector2(side*20,0),Vector2(side*47,-20),Color("dbcfa5"),3.)
		elif role==Names.ROLE_INTERCEPTOR:
			draw_colored_polygon(PackedVector2Array([Vector2(70,0),Vector2(-45,-24),Vector2(-25,-5),Vector2(-60,0),Vector2(-25,5),Vector2(-45,24)]),Color("67868e"))
			for side in [-1,1]:draw_line(Vector2(-40,side*20),Vector2(-65,side*28),Color("d87961"),4.)
		elif role==Names.ROLE_WARDEN:
			draw_circle(Vector2.ZERO,30,Color("37535d"))
			for n in 6:
				var spoke=Vector2.from_angle(n*TAU/6);draw_line(spoke*24,spoke*55,Color("d1ad72"),6.)
			draw_arc(Vector2.ZERO,40,0,TAU,24,Color("b87864"),3.)
		# Pat, 10 Dec 2026 ("Yes to all", side by side item 8a): the swimming Hunter is checked before the static silhouette
		# (unreachable since 241d44ea). WaterMotion.SWIMMING_HUNTER=false restores the static one. Reduced Motion holds its pose.
		elif swimming:Confluence.draw_hunter(self,Palette.motion_phase(sim.elapsed),shade)
		elif ArtTable.enabled and ArtTable.SHAPES.has(role):Art.siren(self,role,shade)
		elif role==Names.ROLE_HUNTER:Confluence.draw_hunter(self,sim.elapsed,shade)
		else:draw_texture_rect(siren_ray,body,false,shade)
		if role==Names.ROLE_SWEEPER:
			for radius in [30,43,56]:draw_arc(Vector2(25,0),radius,-PI*.45,PI*.45,20,Color("e4b273"),2.)
		if pin_time>0:
			for x in [-25.0,0.0,25.0]:
				draw_arc(Vector2(x,0),26,-PI*0.45,PI*0.45,16,Color("85b1b4"),2.0)
			draw_line(Vector2(-40,19),Vector2(40,-19),Color("85b1b4"),2.0)
			draw_line(Vector2(0,26),Vector2(0,60),Color(0.2,0.35,0.4,0.5),1.5)
		if role==Names.ROLE_SENTINEL:
			for side in [-1,1]:
				draw_line(Vector2(-18,side*39),Vector2(14,side*48),Color("b6a58b"),2)
	else:
		draw_arc(Vector2.ZERO,24,0,TAU,6,Color("956d63"),1.5)
		draw_line(Vector2(-12,0),Vector2(12,0),Color("956d63"),1)
	draw_set_transform(world_offset,0,Vector2.ONE*world_scale)
func _dash(a: Vector2,b: Vector2,color: Color,width: float) -> void:
	var distance=a.distance_to(b)
	for n in range(0,int(distance),18): draw_line(a.move_toward(b,n),a.move_toward(b,minf(n+9,distance)),color,width)
func own_craft_rects() -> Array:
	var result=[]
	for id in sim.units.size():
		if not sim.units[id].alive:continue
		var half=(Vector2(74,32) if id==0 else Vector2(26,20))*world_scale
		result.append(Rect2(screen_position(sim.units[id].pos)-half,half*2))
	return result
# The fog's shade for one cell: unknown water is darkest, known water out of sight lighter, water in sight clear.
func fog_alpha(key:Vector2i)->float:
	if not sim.known.has(key):return FOG_UNKNOWN
	return 0.0 if sim.visible(Vector2(key*FOG_CELL)+Vector2.ONE*FOG_CELL*.5) else FOG_UNSEEN
# The fog, feathered (critic 14 Nov: hard-edged 40-unit blocks): each corner of the cell grid takes the mean shade
# of the cells around it, and one triangle mesh blends between corners, so the edge of what the crew knows and sees
# is a soft gradient. The cells and their shades are unchanged.
func _draw_fog(low:Vector2i,high:Vector2i,region:Vector2)->void:
	var cells:=Vector2i(region/float(FOG_CELL))
	var fog_key:=[int(floor(sim.elapsed*FOG_RATE)),low,high,cells,sim.known.size()]
	if fog_key!=_fog_key or not is_same(_fog_mission,sim.mission):
		_fog_key=fog_key;_fog_mission=sim.mission;_fog_shade={}
		for y in range(maxi(low.y-1,0),mini(high.y+1,cells.y)):
			for x in range(maxi(low.x-1,0),mini(high.x+1,cells.x)):_fog_shade[Vector2i(x,y)]=fog_alpha(Vector2i(x,y))
	var shade:Dictionary=_fog_shade
	var corner:=func(x:int,y:int)->float:
		var total:=0.0;var count:=0
		for key in [Vector2i(x-1,y-1),Vector2i(x,y-1),Vector2i(x-1,y),Vector2i(x,y)]:
			if shade.has(key):total+=shade[key];count+=1
		return total/count if count>0 else FOG_UNKNOWN
	var points:=PackedVector2Array();var colors:=PackedColorArray();var indices:=PackedInt32Array()
	for y in range(low.y,high.y):
		for x in range(low.x,high.x):
			var a:Array=[corner.call(x,y),corner.call(x+1,y),corner.call(x+1,y+1),corner.call(x,y+1)]
			if a.max()<=0.0:continue
			var base:=points.size()
			for n in 4:
				points.append(Vector2(x+int(n in [1,2]),y+int(n in [2,3]))*FOG_CELL)
				colors.append(Color(FOG_COLOR,a[n]))
			indices.append_array([base,base+1,base+2,base,base+2,base+3])
	if not indices.is_empty():RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),indices,points,colors)
	# WP-135: the edge of surveyed water is drawn as a thin line (the fog's own shades are too close to read as a patch)
	var edge_colour:=Color(0.42,0.82,0.8,0.42)
	for y in range(low.y,high.y):
		for x in range(low.x,high.x):
			if shade.get(Vector2i(x,y),FOG_UNKNOWN)>=FOG_UNKNOWN:continue
			var at:=Vector2(x,y)*FOG_CELL
			for side in [[Vector2i(0,-1),Vector2.ZERO,Vector2(FOG_CELL,0)],[Vector2i(0,1),Vector2(0,FOG_CELL),Vector2(FOG_CELL,FOG_CELL)],[Vector2i(-1,0),Vector2.ZERO,Vector2(0,FOG_CELL)],[Vector2i(1,0),Vector2(FOG_CELL,0),Vector2(FOG_CELL,FOG_CELL)]]:
				if shade.has(Vector2i(x,y)+side[0]) and shade[Vector2i(x,y)+side[0]]>=FOG_UNKNOWN:draw_line(at+side[1],at+side[2],edge_colour,1.6/world_scale)
# How far each of the 180 ping rays runs from the origin before cover, found once per ping by halving the distance
# (sim.line_clear is clear for every shorter ray once a longer one is). Same rays and same cover as drawing each frame.
func _trace_ping()->void:
	var key:=[sim.ping_origin,sim.geometry_band]
	if key==_ping_key and is_same(_ping_mission,sim.mission) and sim.ping_time<=_ping_last_time and _ping_reach.size()==180:
		_ping_last_time=sim.ping_time;return
	_ping_key=key;_ping_mission=sim.mission;_ping_last_time=sim.ping_time
	_ping_reach.resize(180)
	var far:=3.5*210.0
	for n in 180:
		var direction=Vector2.from_angle(n*TAU/180)
		if sim.line_clear(sim.ping_origin,sim.ping_origin+direction*far):_ping_reach[n]=far;continue
		var lo:=0.0;var hi:=far
		for step in 9:
			var mid:=(lo+hi)*.5
			if sim.line_clear(sim.ping_origin,sim.ping_origin+direction*mid):lo=mid
			else:hi=mid
		_ping_reach[n]=lo
# Where a whole label plate may sit: the chart, not the optical lane beside it. The camera panel opens in that lane, and a
# label placed under it was cut by the panel's edge. The plate's padding stays inside, so no label is drawn cut by an edge.
func label_fit_rect()->Rect2:
	var chart=stable_chart_rect()
	if inner_chart() and hud_label_bounds.size.x>0.:chart=chart.intersection(hud_label_bounds)
	# Open, the panel is solid over the right of the chart: a plate may not reach under it. Folded, only its strip (a blocked
	# rect in world_label_position) is kept clear, so labels use the full width.
	if optical_feed!=null and optical_feed.is_visible_in_tree() and not optical_feed.compact:
		var edge=optical_feed.position.x-LABEL_GAP
		chart.size.x=clampf(edge-chart.position.x,0.,chart.size.x)
	var inset:=LABEL_PAD+LABEL_EDGE
	return chart.grow(-minf(inset,minf(chart.size.x,chart.size.y)*.5))
func world_label_position(p:Vector2,text:String,font_size:int,screen_sized:bool=false) -> Vector2:
	var font=ThemeDB.fallback_font
	var scale:float=1.0 if screen_sized else world_scale
	var actual:int=font_size if screen_sized else label_font(font_size)
	var extent=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,actual)*scale
	var origin=chart_camera.to_screen(p);var fit:=label_fit_rect()
	var blocked=ui_blocked_rects+ship_instrument_rects()+own_craft_rects()+world_label_rects+_tag_rects+card_blocked_rects()+_siren_bodies
	if screen_sized:blocked.append_array(goal_avoid_rects)
	if optical_feed!=null and optical_feed.is_visible_in_tree():blocked.append(optical_feed.get_rect().grow(6))
	if goal_marker!=null and goal_marker.visible and goal_marker.info.has("rect"):blocked.append(Rect2(goal_marker.info.rect))
	var ascent:=font.get_ascent(actual)*scale
	var plate:=LabelLayout.seat(origin-Vector2(0,ascent),extent,fit,blocked,LABEL_GAP)
	return chart_camera.to_world(plate.position+Vector2(0,ascent)) if plate.has_area() else Vector2.INF
# WP-31: a chart label keeps a constant readable on-screen size. Zooming out never goes
# below 12 px; zooming in never grows it past its nominal size.
func label_font(font_size:int)->int:
	return maxi(1,roundi(maxf(12.,minf(font_size*world_scale,float(font_size)))/world_scale))
func world_label_rect(p:Vector2,text:String,font_size:int)->Rect2:
	var font=ThemeDB.fallback_font;var actual=label_font(font_size)
	return Rect2(chart_camera.to_screen(p)-Vector2(0,font.get_ascent(actual)*world_scale),font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,actual)*world_scale)
# UI review C10: the backing plate of a placed label (screen space): its text rectangle plus a few pixels.
func label_plate(p:Vector2,text:String,font_size:int)->Rect2:
	return world_label_rect(p,text,font_size).grow(LABEL_PAD)
func label_plate_colour()->Color:
	return Color(UiStyle.PANEL_FILL,1. if Palette.high_contrast() else .75)
# Placed labels reserve their whole plate, so two plates never overlap.
func reserve_world_label(p:Vector2,text:String,font_size:int)->void:
	world_label_rects.append(label_plate(p,text,font_size))
# Fixed priority order for placement: threat and warning labels, then objectives, then own-craft notes, then landmarks.
# A caller may pass the priority; otherwise it is read from the label (a context means an objective).
func label_priority(text:String,context:Dictionary,given:int=-1)->int:
	if given>=0:return given
	var upper=text.to_upper()
	if "SIREN" in upper or "HEARD" in upper or "SIGHT" in upper:return PRIORITY_THREAT
	if not context.is_empty() or "EXTRACTION" in upper or "WITHDRAWAL" in upper or "AREA" in upper:return PRIORITY_OBJECTIVE
	if upper.begins_with("OWN") or upper.begins_with("MOTOR") or text.length()==1:return PRIORITY_OWN
	return PRIORITY_LANDMARK
func _label(p:Vector2,text:String,color:Color,font_size:int,context:Dictionary={},priority:int=-1) -> void:
	if not tactical_labels():return
	if lock_card_source>=0 and not _kept_under_lock(text,context):return
	if _label_open:_label_queue.append({"p":p,"text":text,"color":color,"font":font_size,"context":context,"priority":label_priority(text,context,priority),"order":_label_queue.size()});return
	_place_label(p,text,color,font_size,context)
# Place and draw the queued labels, most important first (call order within one priority).
func _flush_labels()->void:
	for entry in LeadLabels.group(_lead_pending):_label(entry.pos,LeadLabels.text(entry),entry.color,16)
	_lead_pending.clear()
	_label_open=false
	var queue=_label_queue.duplicate();_label_queue.clear()
	queue.sort_custom(func(a,b):return a.order<b.order if a.priority==b.priority else a.priority<b.priority)
	for item in queue:_place_label(item.p,item.text,item.color,item.font,item.context)
# WP-129: every card, plate and one-off notice a chart label must keep clear of.
func card_blocked_rects()->Array:
	var result:Array=card_rects+notice_rects
	var loss:=notice_loss_rect()
	if loss.has_area():result.append(loss)
	return result
# The loss card's one place (top centre, or the nearest spot that covers no craft or contact), empty when no card is up.
func notice_loss_rect()->Rect2:
	return ThreatRead.loss_card_slot(self,sim) if sim!=null and presenting_mission else Rect2()
# Whether a one-off notice at rect covers no own craft and no held Siren contact.
func notice_clear(rect:Rect2)->bool:
	var box:=rect.grow(6.)
	if own_craft_rects().any(func(r):return r.intersects(box)):return false
	for entry in contact_entries():
		var at:=chart_camera.to_screen(entry.pos)
		if box.intersects(Rect2(at-Vector2.ONE*feedback_font_size*2.,Vector2.ONE*feedback_font_size*4.)):return false
	return true
# WP-129: a lower-priority label that does not fit gives up its trailing " · " parts before it is dropped.
func shorter_label(text:String)->String:
	var cut:=text.rfind(" · ")
	return text.substr(0,cut) if cut>0 else ""
func _place_label(p:Vector2,text:String,color:Color,font_size:int,context:Dictionary) -> void:
	var placed=world_label_position(p,text,font_size)
	while not placed.is_finite() and not shorter_label(text).is_empty():
		text=shorter_label(text);placed=world_label_position(p,text,font_size)
	if placed.is_finite():
		reserve_world_label(placed,text,font_size)
		if not context.is_empty():label_targets.append({"rect":world_label_rect(placed,text,font_size),"context":context})
		if placed.distance_to(p)*world_scale>feedback_font_size*2:draw_line(p,placed,Color(color,.35),1./world_scale)
		# A dark plate behind the text keeps it readable over rings, routes and rock; opaque in high contrast.
		var plate=label_plate(placed,text,font_size)
		var box=StyleBoxFlat.new();box.bg_color=label_plate_colour();box.set_corner_radius_all(maxi(1,roundi(4./world_scale)))
		draw_style_box(box,Rect2((plate.position-world_offset)/world_scale,plate.size/world_scale))
		draw_string_outline(ThemeDB.fallback_font,placed,text,HORIZONTAL_ALIGNMENT_LEFT,-1,label_font(font_size),maxi(1,int(3./world_scale)),Color(.01,.03,.04,.95))
		draw_string(ThemeDB.fallback_font,placed,text,HORIZONTAL_ALIGNMENT_LEFT,-1,label_font(font_size),color)

func _draw_departure() -> void:
	var report=sim.departure_feedback()
	if report.is_empty():return
	var tint=Color(0.52,0.66,0.64,0.72)
	if report.lit:
		var points=PackedVector2Array()
		for p in [Vector2(-42,0),Vector2(-36,-9),Vector2(24,-10),Vector2(40,-6),Vector2(48,0),Vector2(40,6),Vector2(24,10),Vector2(-36,9)]:points.append(report.pos+p.rotated(report.angle))
		tint.a*=report.fade
		draw_colored_polygon(points,Color(0.15,0.25,0.28,0.92*report.fade))
		draw_polyline(points,tint,1.2/world_scale);draw_line(points[-1],points[0],tint,1.2/world_scale)
		for x in [-24,-8,8,24]:
			draw_line(report.pos+Vector2(x,-7).rotated(report.angle),report.pos+Vector2(x,7).rotated(report.angle),Color(0.31,0.44,0.46,0.7*report.fade),1.0/world_scale)
		var nose:Vector2=report.pos+Vector2(36,0).rotated(report.angle)
		draw_circle(nose,2.0/world_scale,Color(0.85,0.75,0.49,report.fade))
		_label(report.pos+Vector2(-20,28),"DEEP TRANSIT",tint,maxi(4,roundi(feedback_font_size/world_scale)))
	# Only this owned receiver's supported bearing: no source dot behind stone,
	# exact countdown, listener reaction, or promised safe crossing.
	if report.receivers.has(sim.selected):
		var own=sim.units[sim.selected]
		_label(own.pos+Vector2(46,-44),"MOTOR %s · %s"%[report.receivers[sim.selected],"MOVING" if report.moving else "RISING"],Color(0.76,0.65,0.43,0.9),maxi(4,roundi(feedback_font_size/world_scale)))
