extends Control
const Names=preload("res://src/names.gd")
const Operations=preload("res://src/presentation/operation_instruments.gd")
const Recovery=preload("res://src/presentation/module_recovery_view.gd")
const WarningChain=preload("res://src/presentation/warning_chain_view.gd")
const Delivery=preload("res://src/presentation/blackwater_delivery_view.gd")
const Witness=preload("res://src/presentation/witness_evacuation_view.gd")
const Ring=preload("res://src/presentation/fleet_ring.gd")
const Oxygen=preload("res://src/presentation/oxygen_reading.gd")
const CHIP_ROWS=4.6
const CHIP_CHART_SHARE=.5
const PROFILE_WORDS={true:"SILENT",false:"LOUD"}
# Craft-anchored status; only offscreen craft acquire bounded edge handles.
var host
var buttons:Array=[]
var telemetry:Array=[]
var readouts:Array=[]
var progress_layer:Control
var gesture=preload("res://src/input/map_gesture.gd").new()
var pressed_unit=-1
var pressed_units:Array=[]
var last_selected=-1
var detail_until=0.
var was_visible=false
func setup(owner):
 host=owner;mouse_filter=Control.MOUSE_FILTER_IGNORE
 for id in 3:
  var unit=id
  var button=host._button(self,"",func():_activate(unit),"fleet_"+["q","a","b"][id])
  button.autowrap_mode=TextServer.AUTOWRAP_OFF;button.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
  button.mouse_filter=Control.MOUSE_FILTER_IGNORE
  button.alignment=HORIZONTAL_ALIGNMENT_LEFT;buttons.append(button)
  var reading=Label.new();reading.mouse_filter=Control.MOUSE_FILTER_IGNORE
  reading.autowrap_mode=TextServer.AUTOWRAP_OFF;reading.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
  add_child(reading);telemetry.append(reading)
 progress_layer=Control.new();progress_layer.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(progress_layer);progress_layer.draw.connect(_draw_progress)
func handle_input(event)->bool:
 if event is InputEventMouse and event.device==InputEvent.DEVICE_ID_EMULATION:return false
 var kind="";var index=-1;var point=Vector2.ZERO
 if event is InputEventScreenTouch:
  if event.canceled:
   var owned=gesture.active();gesture.cancel();pressed_unit=-1;return owned
  kind="press" if event.pressed else "release";index=event.index;point=event.position
 elif event is InputEventScreenDrag:kind="move";index=event.index;point=event.position
 elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:kind="press" if event.pressed else "release";point=event.position
 elif event is InputEventMouseMotion:kind="move";point=event.position
 if kind.is_empty():return false
 if not gesture.active():
  if kind!="press" or not is_visible_in_tree():return false
  for control in host.mission_hud.action_controls().values():
   if control not in buttons and control.get_global_rect().has_point(point):return false
  pressed_units.clear()
  for id in buttons.size():
   if buttons[id].is_visible_in_tree() and buttons[id].get_global_rect().has_point(point):pressed_units.append(id)
  if pressed_units.is_empty():return false
  pressed_unit=pressed_units[0]
  # A water finger that was already down belongs to this whole gesture too.
  # Preserve its multi-touch history before transferring ownership from map.
  for pointer in host.map_gesture.touches:
   gesture.feed("press",pointer,host.map_gesture.touches[pointer])
  host.map_gesture.cancel();host.knock_press.clear()
 var action=gesture.feed(kind,index,point)
 if action.has("zoom"):host.ocean.zoom_at(action.zoom,action.anchor-host.ocean.global_position)
 if action.has("pan"):host.ocean.pan_chart(action.pan)
 if action.get("navigation",false):host._view_changed()
 if action.has("pan") or action.has("zoom"):host._refresh()
 if action.has("tap") and pressed_unit>=0 and buttons[pressed_unit].get_global_rect().has_point(point):
  var offscreen=readouts.any(func(r):return r.unit==pressed_unit and r.offscreen)
  if offscreen:_activate(pressed_unit)
  else:
   var targets=host.ocean.contexts_at(point-host.ocean.global_position,host.ui_touch_height)
   # A projected badge still owns its craft; include real overlapping jobs.
   for id in pressed_units:
    if not targets.any(func(c):return c.kind=="craft" and c.unit==id):targets.append({"kind":"craft","unit":id,"pos":host.sim.units[id].pos})
   host.mission_hud.open_targets(targets)
 if not gesture.active():pressed_unit=-1
 return true
func _activate(id:int):
 if not host.sim.units[id].alive:return
 var offscreen=readouts.any(func(r):return r.unit==id and r.offscreen)
 if not offscreen or (host.sim.selected==id and host.ocean.chart_camera.mode=="follow"):
  if host.sim.selected!=id:host._order("select",{"unit":id})
  host.mission_hud.open("craft",{"kind":"craft","unit":id,"pos":host.sim.units[id].pos})
 else:
  # WP-129: a tap on an edge chip only selects the craft; the camera keeps its view (FOCUS brings the craft back).
  if host.sim.selected!=id:host._order("select",{"unit":id})
func task(id:int)->String:
 var recovery=Witness.task(host.sim,id)
 if recovery.is_empty():recovery=Recovery.task(host.sim,id)
 if recovery.is_empty():recovery=Delivery.task(host.sim,id)
 if recovery.is_empty():recovery=WarningChain.task(host.sim,id)
 var detail=recovery if not recovery.is_empty() else _ordinary_task(id)
 for cargo in [Witness.cargo(host.sim,id),Recovery.cargo(host.sim,id),Delivery.cargo(host.sim,id)]:
  if not cargo.is_empty():detail+="\n"+cargo
 return detail
func status(id:int)->String:
 var sim=host.sim
 var reserve="HULL %d · O₂ %s"%[roundi(sim.hull),Oxygen.text(sim)] if id==0 else "BAT %d%%"%roundi(sim.units[id].battery)
 var u=sim.units[id];var band=sim.Depth.NAMES[u.band]
 if not u.transition.is_empty():band+=" → "+sim.Depth.NAMES[u.transition.to]+" %.1fs"%u.transition.remaining
 # WP-98: the reserves are one whole line; the depth band joins the craft's first task line ("MIDDLE · READY · SILENT · MOTION ~0m").
 var lines:=task(id).split("\n")
 lines[0]=band+" · "+lines[0]
 return reserve+"\n"+"\n".join(lines)
func _ordinary_task(id:int)->String:
 var sim=host.sim;var u=sim.units[id];var work=sim.capture_feedback(id)
 if work.unit>=0:
  var site=preload("res://src/simulation/photo_capture.gd").obj(sim,work.target)
  var verb={"receiver":"LISTEN","exchange":"SAMPLE","uplink":"LINK","actuator":"OPERATE"}.get(site.get("kind",""),"PHOTO")
  var operation=Operations.operation(sim,work.target)
  if not operation.is_empty():verb=operation.action
  if id>0 and site.get("sampler_compatible",false) and sim.equipment_feedback().get("fitted",{}).get(Names.CRAFT_DRONE_A if id==1 else Names.CRAFT_DRONE_B,"")=="drone_sampler":verb="FIELD SAMPLE"
  return "%s %d%% · %s"%[verb,clampi(floori(work.elapsed/maxf(.01,work.duration)*100),0,100),site.name]
 var scout=sim.scout_context(id)
 if scout.state=="stopped":return "SCOUT STOP · "+("BRAKING" if u.vel.length()>2 else "HOLDING")+" · ROUTE KEPT"
 if scout.state=="armed":return "SCOUT · OWN CONTACT GUARD"
 if u.has("chart_stop"):return "CHART STOP · REPLAN"
 if not u.hold.is_empty():return "FLEET GUARD" if u.hold=="CONTACT" else "HOLD · ROUTE KEPT"
 var state="ROUTE %d"%u.route.size() if not u.route.is_empty() else "BRAKING" if u.vel.length()>2 else "READY"
 # Quietus states its profile on every chip: SILENT or LOUD (the silent segment's GO SILENT / GO LOUD toggles it).
 if id==0:return state+" · "+PROFILE_WORDS[bool(u.silent)]+(" · MOTION ~%dm"%roundi(sim.motion_radius(id)) if id==sim.selected else "")
 return state+" · "+("LOW" if u.silent else "OPEN")+" · "+("QUIET42" if u.get("drone_drive","")=="quiet" else "TRANSIT96")
func _layout_commands():
 var hud=host.mission_hud
 if not host.advanced_orders or hud.sheet.visible or hud.ring_buttons.is_empty() or hud.order_dock.visible:return
 var subject=host.sim.units[hud.subject.get("unit",host.sim.selected)].pos if hud.subject.get("kind","")=="craft" else hud.subject.get("pos",host.sim.units[host.sim.selected].pos)
 hud.anchor=host.ocean.screen_position(subject)
 var h=host.ui_touch_height
 var half=Vector2.ONE*(hud.ring_radius+h*.65)
 for button in hud.ring_buttons+[hud.close_button]:
  var rect=button.get_rect()
  half=half.max((rect.position-hud.center).abs()).max((rect.end-hud.center).abs())
 var at=host.ocean.screen_position(host.sim.units[host.sim.selected].pos)
 var protected=host.ocean.own_craft_rects().filter(func(r):return r.get_center().distance_to(at)<1.)
 var heading=host.sim.units[host.sim.selected].angle
 for i in protected.size():
  var body=protected[i].size/2
  var turned=Vector2(absf(cos(heading))*body.x+absf(sin(heading))*body.y,absf(sin(heading))*body.x+absf(cos(heading))*body.y).max(body)
  protected[i]=Rect2(at-turned,turned*2)
 protected.append(host.pause_button.get_rect())
 protected.append_array(hud.threat_rects())
 var top=maxf(h+24,hud.threat_floor(false))
 var safe=Rect2(Vector2(12,top),Vector2(maxf(1,host.size.x-24),maxf(1,host.size.y-top-12)))
 var center=Ring.command_center(hud.anchor,safe,half,protected)
 var delta=center-hud.center
 var edge:=Rect2(Vector2.ZERO,hud.size).grow(-hud.edge_margin(h))
 # A cover-screen wheel can already be fitted to an ellipse by StatusView.
 # Do not move that fitted surface past the edge when protecting the hull.
 if hud.ring_buttons.any(func(b):return not edge.encloses(Rect2(b.position+delta,b.size))):
  if hud.ring_buttons.any(func(b):return not edge.encloses(b.get_rect())):
   preload("res://src/presentation/status_text/status_view.gd").fit_grid(hud,edge)
  return
 hud.center=center
 for button in hud.ring_buttons+[hud.close_button]:button.position+=delta
 hud.queue_redraw()
func refresh(blocked:Array):
 if not host.mission_hud.inner_layout():_layout_commands()
 size=host.size;readouts.clear()
 if not visible:gesture.cancel();pressed_unit=-1
 var sim=host.sim;var ocean=host.ocean;var h=host.ui_touch_height;var font_size=maxi(14,roundi(h*.26));var font=ThemeDB.fallback_font
 if sim.selected!=last_selected or (visible and not was_visible):detail_until=sim.elapsed+3.;last_selected=sim.selected
 was_visible=visible
 var safe=Rect2(ocean.chart_origin()+Vector2(12,h+24),Vector2(maxf(h,ocean.chart_width()-24),maxf(h,size.y-h*2-54)))
 if host.mission_hud.inner_layout():safe=host.mission_hud.chart_label_bounds().grow(-12.)
 if not safe.has_area():return
 var site_targets=ocean.objective_touch_rects(h)
 var occupied=blocked.duplicate();occupied.append_array(site_targets)
 if ocean.inner_chart():occupied.append_array(ocean.siren_body_rects())
 var positions=sim.units.map(func(u):return ocean.screen_position(u.pos))
 var viewport=ocean.stable_chart_rect()
 # Bodies clipped by the viewport or covered by actual controls get an edge
 # handle. Fully exposed craft keep their target exactly on the physical body.
 var on_screen=positions.map(func(at):
  var box=Rect2(at-Vector2.ONE*h/2,Vector2.ONE*h)
  return viewport.encloses(box) and not blocked.any(func(r):return r.intersects(box)))
 for id in 3:
  if sim.units[id].alive and on_screen[id]:occupied.append(Rect2(positions[id]-Vector2.ONE*h/2,Vector2.ONE*h).grow(6))
 var order=[0,1,2];order.sort_custom(func(a,b):return a<b if on_screen[a]==on_screen[b] else not on_screen[a])
 for id in order:
  var b=buttons[id];var reading=telemetry[id];var u=sim.units[id];b.visible=visible and u.alive;reading.hide()
  if not b.visible:continue
  var at:Vector2=positions[id];var offscreen=not on_screen[id];var bearing=(at-safe.get_center()).normalized()
  # WP-129: an edge chip names its craft and points to it ("DRONE B ↗"), so it is wider than a touch square.
  var edge_word:=_edge_word(id,bearing);var edge_width:float=h*.9+font.get_string_size(edge_word,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x+16.
  var box=Ring.edge_rect(at,safe,h,occupied,edge_width) if offscreen else Rect2(at-Vector2.ONE*h/2,Vector2.ONE*h)
  # Keep actual body/site coincidence under the nearest-owner input rule.
  # Only the oversized badge brushing a nearby site needs another position.
  var projected=not offscreen and site_targets.any(func(r):return r.intersects(box) and not r.has_point(at))
  # A narrow chart can put distinct physical hulls closer than a full touch
  # target. Project their badges too, retaining the real hull hit geometry.
  if not offscreen:
   for peer in 3:
    if peer!=id and sim.units[peer].alive and on_screen[peer] and box.intersects(Rect2(positions[peer]-Vector2.ONE*h/2,Vector2.ONE*h)):projected=true
  if projected:
   var center=Ring.command_center(at,safe,Vector2.ONE*h/2,occupied)
   box=Rect2(center-Vector2.ONE*h/2,Vector2.ONE*h)
   if occupied.any(func(r):return r.intersects(box.grow(3))):box=Ring.edge_rect(at,safe,h,occupied,edge_width)
  if not box.has_area():b.hide();continue # FLEET remains available if all edges are occupied.
  occupied.append(box.grow(5))
  # WP-129: an on-screen craft wears its name beside the craft (above its ring), reserved like the chip itself.
  var tag_rect:=Rect2()
  if not offscreen:
   var tag_size:=font.get_string_size(_tag_word(id,sim),HORIZONTAL_ALIGNMENT_LEFT,-1,maxi(14,roundi(h*.2)))+Vector2(10,5)
   tag_rect=Rect2(box.get_center()+Vector2(-tag_size.x/2,-h*.5-tag_size.y-2),tag_size)
   var tag_bounds:Rect2=safe if host.mission_hud.inner_layout() else viewport
   if host.mission_hud.inner_layout():
    tag_rect=preload("res://src/presentation/chart_label_layout.gd").seat(tag_rect.position,tag_rect.size,tag_bounds,occupied)
   else:tag_rect.position=tag_rect.position.clamp(tag_bounds.position,tag_bounds.end-tag_rect.size)
   occupied.append(tag_rect.grow(3))
  b.position=box.position;b.custom_minimum_size=box.size;b.size=box.size;b.text="";b.add_theme_stylebox_override("normal",StyleBoxEmpty.new());b.add_theme_stylebox_override("hover",StyleBoxEmpty.new());b.add_theme_stylebox_override("pressed",StyleBoxEmpty.new());b.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
  var reserves=Ring.reserves(sim,id,ocean.oxygen_capacity)
  reading.text=status(id);b.tooltip_text=u.name+"\n"+reading.text
  var active=sim.capture_feedback(id).unit>=0 or sim.scout_context(id).state=="stopped" or u.has("chart_stop") or Recovery.active(sim,id) or Delivery.active(sim,id) or WarningChain.connected(sim,id) or Witness.active(sim,id)
  var progress=Witness.work(sim,id)
  if progress.unit<0:progress=Recovery.work(sim,id)
  if progress.unit<0:progress=Delivery.work(sim,id)
  if progress.unit<0:progress=sim.capture_feedback(id)
  var cues=[]
  if WarningChain.connected(sim,id):cues.append("PWR")
  if not sim.module_recovery_status().cargo[id].is_empty():cues.append("KIT")
  var material=sim.Glass.artifact(sim)
  if not material.is_empty() and material.state=="cargo" and material.carrier==id:cues.append("MATERIAL")
  if sim.Choir.towing(sim,id):cues.append("TOW")
  if sim.Choir.applies(sim.mission):
   var industrial=sim.mission.iron_choir.artifact
   if not industrial.is_empty() and industrial.state=="cargo" and industrial.carrier==id:cues.append("MATERIAL")
  if not Delivery.cargo(sim,id).is_empty():cues.append("DATA")
  if Witness.carries(sim,id):cues.append("WITNESS")
  if sim.scout_context(id).state=="stopped":cues.append("SCOUT BRAKE" if u.vel.length()>2 else "SCOUT HOLD")
  elif u.has("chart_stop"):cues.append("CHART STOP")
  var detailed:bool=ocean.tactical_labels()
  var captions=(cues if detailed else []).map(func(cue):return {"PWR":"SHORE POWER","KIT":"INERT KIT","DATA":"DATA ABOARD" if id==0 else "RAW DATA"}.get(cue,cue))
  var cue_rect=Rect2()
  if not offscreen and not captions.is_empty():
   var width=0.
   for caption in captions:width=maxf(width,font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x+10)
   cue_rect=Rect2(box.get_center()+Vector2(-width/2,h*.78-font_size),Vector2(width,captions.size()*(font_size+3)))
   if host.mission_hud.inner_layout():cue_rect=preload("res://src/presentation/chart_label_layout.gd").seat(cue_rect.position,cue_rect.size,safe,occupied)
   if cue_rect.has_area():occupied.append(cue_rect)
  var critical=reserves.any(func(r):return r.critical)
  var show_detail=detailed and id==sim.selected and (sim.paused or sim.elapsed<detail_until)
  if show_detail or (critical and detailed):
   if not show_detail:reading.text=Names.UNIT_LETTERS[id]+" · "+" · ".join(reserves.filter(func(r):return r.critical).map(func(r):return "O₂ %s"%Oxygen.text(sim) if r.label=="O₂" else "%s %d%s"%[r.label,roundi(r.value),"%" if id>0 else ""]))
   var plate=StyleBoxFlat.new();plate.bg_color=Color(.015,.045,.06,.78);plate.set_content_margin_all(8);plate.border_width_bottom=1;plate.border_color=Color("b78565") if critical else Color("4a7779")
   reading.add_theme_stylebox_override("normal",plate);reading.add_theme_font_size_override("font_size",font_size)
   reading.add_theme_color_override("font_color",Color("ffc097") if critical else Color("b6dcd7"))
   var measured=0.
   for line in reading.text.split("\n"):measured=maxf(measured,font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x)
   # A line wider than the chip wraps onto another line; no word is cut with an ellipsis.
   # WP-98: the chip may grow to half the chart's width (never under 4.6 touch rows) so a readout line stays whole.
   var wide:=minf(measured+20,maxf(h*CHIP_ROWS,safe.size.x*CHIP_CHART_SHARE))
   if host.mission_hud.inner_layout():wide=minf(wide,safe.size.x)
   reading.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;reading.text_overrun_behavior=TextServer.OVERRUN_NO_TRIMMING
   var wrapped:=font.get_multiline_string_size(reading.text,HORIZONTAL_ALIGNMENT_LEFT,wide-16,font_size,-1,TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE)
   var extent=Vector2(wide,wrapped.y+16+4)
   var desired=box.position+Vector2(h+10,0)
   var detail_box=Rect2(desired.clamp(safe.position,safe.end-extent),extent)
   var candidates=[detail_box]
   for offset in [Vector2(-extent.x-10,0),Vector2(0,h+10),Vector2(0,-extent.y-10),Vector2(-extent.x-10,h+10)]:
    candidates.append(Rect2((box.position+offset).clamp(safe.position,safe.end-extent),extent))
   var found=false
   var water=Rect2(ocean.world_offset,ocean.world_size()*ocean.world_scale)
   for candidate in candidates:
    if water.has_point(candidate.get_center()) and not occupied.any(func(r):return r.intersects(candidate.grow(3))):detail_box=candidate;found=true;break
   if not found and show_detail:
    # Projected handles can exhaust the nearby label seats. Search the same
    # safe chart edges before hiding exact selected reserves during planning.
    # Read-only telemetry forwards taps to water. Its anchor must not land in
    # FIT's letterbox, whose inverse projection is outside the operation.
    var label_safe=safe.intersection(Rect2(water.position-extent/2,water.size+extent))
    var center=Ring.command_center(desired+extent/2,label_safe,extent/2,occupied)
    var candidate=Rect2(center-extent/2,extent)
    if safe.encloses(candidate) and water.has_point(candidate.get_center()) and not occupied.any(func(r):return r.intersects(candidate.grow(3))):detail_box=candidate;found=true
   if not found and host.mission_hud.inner_layout():
    var clear:=preload("res://src/presentation/chart_label_layout.gd").seat(desired,extent,safe,occupied)
    if clear.has_area():detail_box=clear;found=true
   reading.visible=found or (critical and not host.mission_hud.inner_layout());reading.position=detail_box.position;reading.size=extent
   if reading.visible:occupied.append(detail_box.grow(5))
  var bounds=box.merge(cue_rect) if cue_rect.has_area() else box
  if reading.visible:bounds=bounds.merge(reading.get_rect())
  readouts.append({"unit":id,"rect":bounds,"handle_rect":box,"text_rect":reading.get_rect() if reading.visible else Rect2(),"text":reading.text if reading.visible else Names.UNIT_LETTERS[id]+" · "+" · ".join(captions),"anchor":at,"offscreen":offscreen,"direction":bearing,"progress":progress,"ring":not offscreen,"reserves":reserves,"cues":cues,"captions":captions,"active":active,"detail_visible":reading.visible,"tag_rect":tag_rect,"edge_word":edge_word})
  readouts.back().projected=projected
 for reading in readouts:
  # Near-coincident bodies must not masquerade as whichever badge painted last.
  reading.cluster=[]
  for other in readouts:
   if other.unit==reading.unit or (not reading.offscreen and not other.offscreen and reading.anchor.distance_to(other.anchor)<h*.2):reading.cluster.append(other.unit)
  reading.identity=Names.UNIT_LETTERS[reading.unit]+(" +%d"%(reading.cluster.size()-1) if reading.cluster.size()>1 else "")
 queue_redraw();progress_layer.queue_redraw()
# WP-129: an edge chip is wider than its ring; the ring sits at the chip's left end.
func _ring_center(reading:Dictionary,h:float)->Vector2:
 var box:Rect2=reading.handle_rect
 return Vector2(box.position.x+h/2,box.get_center().y) if reading.offscreen else box.get_center()
func _paint_order()->Array:
 var result=readouts.duplicate();var selected=host.sim.selected
 result.sort_custom(func(a,b):return a.unit<b.unit if (a.unit==selected)==(b.unit==selected) else a.unit!=selected)
 return result
func _draw():
 var h=host.ui_touch_height if host!=null else 48.;var text_size=maxi(14,roundi(h*.26))
 for reading in _paint_order():
  var center:Vector2=_ring_center(reading,h);var id:int=reading.unit;var selected=id==host.sim.selected;var ink=Color("c0e8df") if selected else Color("8ec3c2")
  if reading.get("projected",false):draw_line(reading.anchor,center,Color("476f79"),1.5,true)
  if reading.offscreen:
   draw_style_box(_edge_style(selected),reading.handle_rect)
   var word_at:Vector2=Vector2(reading.handle_rect.position.x+h*.9+(reading.handle_rect.size.x-h*.9)/2,center.y)  # WP-129: the ring sits at the chip's left, the craft's name and arrow to its right
   _text(reading.edge_word,word_at+Vector2(0,h*.1),text_size,ink)
  else:
   draw_arc(center,h*.44,0,TAU,64,Color(.01,.045,.055,.7),6,true)
  Ring.draw_gauge(self,center,h*.44,reading.reserves,selected)
  if not reading.offscreen:
   var representative=host.sim.selected if host.sim.selected in reading.cluster else reading.cluster.back()
   if id==representative:
    if reading.cluster.size()>1:
     var small=maxi(14,roundi(h*.2));var tag:Rect2=reading.tag_rect
     if tag.has_area():
      var word:=_tag_word(id,host.sim)+" +%d"%(reading.cluster.size()-1);var wide:=maxf(tag.size.x,ThemeDB.fallback_font.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,small).x+10)
      draw_rect(Rect2(tag.get_center().x-wide/2,tag.position.y,wide,tag.size.y),Color("102e37"));_text(word,tag.position+Vector2(tag.size.x/2,small),small,ink)
    else:
     # WP-129: the craft's name (QUIETUS, DRONE A, DRONE B), not a letter, above the craft's ring.
     var tag:Rect2=reading.tag_rect;var small=maxi(14,roundi(h*.2))
     if tag.has_area():draw_rect(tag,Color("102e37"));_text(_tag_word(id,host.sim),tag.position+Vector2(tag.size.x/2,small),small,ink)
  for n in reading.cues.size():
   var cue=reading.cues[n] if reading.offscreen else reading.captions[n]
   if reading.offscreen:cue={"DATA":"ABOARD" if id==0 else "RAW","SCOUT BRAKE":"BRAKE","SCOUT HOLD":"SCOUT","CHART STOP":"CHART"}.get(cue,cue)
   _text(cue,center+Vector2(0,h*((.25 if reading.progress.unit>=0 else .06)+n*.19) if reading.offscreen else h*.78+n*(text_size+3)),maxi(14,roundi(h*.2)) if reading.offscreen else text_size,Color("e2bc82"))
  if reading.progress.unit>=0:
   var percent=clampi(floori(reading.progress.elapsed/maxf(.01,reading.progress.duration)*100),0,100)
   _text("%d%%"%percent,center+Vector2(0,h*(.05 if reading.offscreen else .31)),maxi(14,roundi(h*.2)) if reading.offscreen else text_size,ink)
# WP-129: the craft's name for its chip. A cluster of near-coincident craft wears one chip: "DRONE A +1".
func _tag_word(id:int,_sim)->String:
 return Names.UNIT_NAMES[id]
func _edge_word(id:int,bearing:Vector2)->String:
 return Names.UNIT_NAMES[id]+" "+["→","↘","↓","↙","←","↖","↑","↗"][posmod(roundi(bearing.angle()/(PI/4)),8)]
func _text(text:String,at:Vector2,font_size:int,color:Color):
 var font=ThemeDB.fallback_font;var width=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
 draw_string_outline(font,at-Vector2(width/2,0),text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,5,Color("061820"));draw_string(font,at-Vector2(width/2,0),text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)
func _edge_style(selected:bool)->StyleBoxFlat:
 var style=StyleBoxFlat.new();style.bg_color=Color(.015,.06,.075,.92);style.border_color=Color("83d7ce") if selected else Color("476f79");style.set_border_width_all(1);style.set_corner_radius_all(8);return style
func _draw_progress():
 for reading in _paint_order():
  var progress=reading.progress
  if progress.unit>=0:
   var fraction=clampf(progress.elapsed/maxf(.01,progress.duration),0,1)
   progress_layer.draw_arc(_ring_center(reading,host.ui_touch_height),host.ui_touch_height*.5,-PI/2,-PI/2+TAU*fraction,64,Color("e9cb8c"),3,true)
