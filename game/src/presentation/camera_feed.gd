extends Control
const Names=preload("res://src/names.gd")
var sim
var receiver_font_size=17
var touch_height=48.0
const Settings=preload("res://src/presentation/frontend/frontend_settings.gd")
var optics=preload("res://src/presentation/evidence_catalog.gd").IMAGES
var foundry=preload("res://assets/structures/foundry.png")
const ReceiverScene=preload("res://src/presentation/receiver_scene.gd")
const PHOSPHOR=Color("8cdcd3")
const PhotoView=preload("res://src/presentation/photo_view.gd")
const Priced=preload("res://src/presentation/photo_pricing/photo_pricing_overlay.gd")
const Photo=preload("res://src/simulation/photo_capture.gd")
const Quality=preload("res://src/presentation/quality/quality_table.gd")
const Shutter=preload("res://src/presentation/photo_shutter/shutter.gd")
const ShutterTable=preload("res://src/presentation/photo_shutter/shutter_table.gd")
const ForecastRule=preload("res://src/photo_grade/frame_forecast.gd")
const NextStep=preload("res://src/photo_grade/next_step.gd")
const GradeRule=preload("res://src/photo_grade/grade_on_secure.gd")
const ThreatRead=preload("res://src/presentation/threat_read/threat_read.gd")
const PricingTable=preload("res://src/simulation/photo_pricing/photo_pricing_table.gd")
var shutter_rect:=Rect2()
var stop_rect:=Rect2()
var lock_text:=""
var cost_text:=""
var more_text:=""
var more_label:Label
var shutter_refusal:=""
var shutter_since:=-1  # WP-108: tick (ms) when the SHUTTER last appeared; -1 while it is not drawn
var forecast_text:=""
var _vm:Dictionary={}
var _shot_count:=-1
var _shot_seen_reset:=true
var _filed_at:=-10.0
var _filed:Dictionary={}
var _frame:Dictionary={}
var _vm_age:=1.0
var _vm_key:=""
var _buttons:Array=[]
var quality_rect:=Rect2()
var picture_rect:=Rect2()
var footer_rect:=Rect2()
var footer_scroll:ScrollContainer
var footer_label:Label
var time:=0.0
var compact:=false
var toggle_rect:=Rect2()
# ART1 publishes own cached optics only. Flash preview is deliberately excluded.
var art_lamp_pos:=Vector2.ZERO
var art_lamp_aim:=0.0
var art_lamp_fov:=0.0
var art_lamp_range:=0.0
var art_lamp_strength:=0.0
var art_lamp_unit:=-1
var art_lamp_band:=-1
var art_lamp_mission:=-1
var art_lamp_clock:=-1.0
var art_lamp_source:Dictionary={}
func art_lamp_current(state)->bool:
	return visible and state!=null and is_same(state.mission,art_lamp_source) and art_lamp_unit==state.selected and art_lamp_unit>=0 and art_lamp_unit<state.units.size() and state.units[art_lamp_unit].alive and state.units[art_lamp_unit].band==art_lamp_band and state.mission.id==art_lamp_mission and state.elapsed>=art_lamp_clock and state.elapsed-art_lamp_clock<.3 and state.outcome.is_empty() and art_lamp_strength>0
static func fit_caption(text:String,width:float,font_size:int)->String:
	var font=ThemeDB.fallback_font
	if font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x<=width:return text
	var shortened=text
	while not shortened.is_empty() and font.get_string_size(shortened+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>width:shortened=shortened.left(shortened.length()-1)
	return shortened+"…"
static func acquisition_progress(state)->float:
	var clock=state.capture_feedback()
	return clampf(clock.elapsed/clock.duration,0,1) if clock.duration>0 else 0.
func _ready() -> void:
	clip_contents=true; mouse_filter=Control.MOUSE_FILTER_STOP
	visibility_changed.connect(_retire_hidden_toggle)
	footer_scroll=ScrollContainer.new();footer_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;add_child(footer_scroll)
	footer_label=Label.new();footer_label.autowrap_mode=TextServer.AUTOWRAP_WORD;footer_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL;footer_scroll.add_child(footer_label)
	more_label=Label.new();more_label.mouse_filter=Control.MOUSE_FILTER_IGNORE;more_label.hide();add_child(more_label)
	var chip:=StyleBoxFlat.new();chip.bg_color=Color(ShutterTable.COLORS.fill);chip.content_margin_left=6;chip.content_margin_right=6;more_label.add_theme_stylebox_override("normal",chip)
	more_label.add_theme_color_override("font_color",Color(ShutterTable.COLORS.ready))
func _process(dt: float) -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE if compact else Control.MOUSE_FILTER_STOP
	if not Settings.reduced_motion():time+=dt
	_vm_age+=dt;queue_redraw()
	if sim!=null and sim.mission.has("id"):
		var shots:Array=Photo.peek(sim).shots
		if shots.size()!=_shot_count:
			if shots.size()>_shot_count and _shot_count>=0 and not _shot_seen_reset:_filed_at=time;_filed=shots.back()
			_shot_count=shots.size();_shot_seen_reset=false
# The subject this panel shows: the live exposure, else the viewfinder of the
# selected craft when it has a photographic subject near.
func subject_view() -> Dictionary:
	if sim==null:return {}
	if sim.capture_unit>=0 and sim.selected==sim.capture_unit:
		var o=Photo.obj(sim,sim.capture_target)
		return {"o":o,"index":sim.capture_target,"unit":sim.capture_unit,"live":true} if Photo.applies(o) else {}
	if sim.capture_unit>=0:return {}
	var preview=Photo.preview(sim,sim.selected)
	if preview.is_empty():return {}
	preview["live"]=false
	return preview
static func viewfinder_visible(state) -> bool:
	if state==null:return false
	if state.capture_unit>=0:return state.selected==state.capture_unit
	return not Photo.preview(state,state.selected).is_empty()
var toggle_seat=preload("res://src/presentation/retiring_control_seat.gd").new()
func _retire_hidden_toggle() -> void:
	if not is_visible_in_tree():
		toggle_seat.update(Rect2())
		toggle_rect=Rect2()
var owned_pointers:Dictionary={}
var owned_emulated_mouse:=false
var details_touch=preload("res://src/presentation/touch_scroll.gd").new()
func route_input(event:InputEvent)->bool:
	if footer_scroll!=null and details_touch.feed(footer_scroll,event):return true
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouse):return false
	var id=event.index if event is InputEventScreenTouch or event is InputEventScreenDrag else -1
	# Godot dispatches the primary touch's mouse partner first. Latch its
	# original target through release, even if a fold moves the panel. Secondary
	# fingers cannot acquire or clear this mouse ownership.
	if event is InputEventMouse and event.device==InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
			var point=event.position-global_position
			owned_emulated_mouse=is_visible_in_tree() and _hit(point)
		var owned=owned_emulated_mouse
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:owned_emulated_mouse=false
		return owned
	var press=(event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT)
	var release=(event is InputEventScreenTouch and not event.pressed) or (event is InputEventMouseButton and not event.pressed)
	if release:
		var owned=owned_pointers.has(id);owned_pointers.erase(id);return owned
	if not press:return owned_pointers.has(id)
	if not is_visible_in_tree():return false
	var point=event.position-global_position
	if not _hit(point):return false
	owned_pointers[id]=true
	var local=event.duplicate();local.position=point;_gui_input(local)
	return true
# Folded to its strip, the panel owns only its OPEN button: every other tap on the strip reaches the chart
# (critic 14 Nov: a tap meant for a craft or relay under it opened the panel). Unfolded it is a solid panel.
func blocks_point(global_point:Vector2)->bool:
	if not is_visible_in_tree():return false
	return toggle_rect.has_point(global_point-global_position) if compact else get_global_rect().has_point(global_point)
func _compact_title()->String:
	return "OPTICS / "+sim.units[sim.selected].name if sim!=null and sim.selected>=0 and sim.selected<sim.units.size() else "OPTICS"
# The folded strip is as wide as its title and button need, not the whole dock lane, so it hides little of the chart.
func compact_width()->float:
	var fs:=maxi(17,receiver_font_size)
	var button:=maxf(touch_height,fs*6.)
	return ceilf(ThemeDB.fallback_font.get_string_size(_compact_title(),HORIZONTAL_ALIGNMENT_LEFT,-1,receiver_font_size).x+button+40.)
func _hit(point:Vector2)->bool:
	return toggle_rect.has_point(point) or shutter_rect.has_point(point) or stop_rect.has_point(point) or _buttons.any(func(b):return b.rect.has_point(point))
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.device==InputEvent.DEVICE_ID_EMULATION:return
	var tap=(event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT) or (event is InputEventScreenTouch and event.pressed)
	if not tap or sim==null:return
	var point=event.position
	if toggle_rect.has_point(point):
		compact=not compact;accept_event();queue_redraw();return
	if shutter_rect.has_point(point):
		# WP-108: a SHUTTER that has only just appeared swallows the tap without taking a picture.
		if shutter_since<0 or Time.get_ticks_msec()-shutter_since<ShutterTable.ARM_MS:accept_event();return
		Shutter.press(self);_vm_age=1.0;accept_event();return
	if stop_rect.has_point(point):
		Shutter.stop(self);_vm_age=1.0;accept_event();return
	for button in _buttons:
		if button.rect.has_point(point):
			sim.command("frame",button.args);_vm_age=1.0;accept_event();return
func preferred_width()->float:
	# Reserve the full flash + tight + focus row at the largest selected text size.
	var button_width=maxf(maxf(48,touch_height)+4,maxi(17,receiver_font_size)*6.)
	return maxf(480,maxf(touch_height*7.5,button_width*3+16))
func preferred_height()->float:
	return 100000. # The dock uses the available height; its details scroll independently.
func _draw_toggle()->void:
	var fs=maxi(17,receiver_font_size)
	toggle_rect=Rect2(size.x-maxf(touch_height,fs*6.)-8,4,maxf(touch_height,fs*6.),maxf(touch_height,fs+14.))
	draw_rect(toggle_rect,Color("12333a"));draw_rect(toggle_rect,PHOSPHOR,false,1)
	draw_string(ThemeDB.fallback_font,toggle_rect.position+Vector2(8,toggle_rect.size.y*.68),"OPEN" if compact else "FOLD",HORIZONTAL_ALIGNMENT_LEFT,toggle_rect.size.x-16,fs,PHOSPHOR)
func _draw_photo(t:Dictionary) -> void:
	var o:Dictionary=t.o;var uid:int=t.unit;var live:bool=t.get("live",false)
	var font=ThemeDB.fallback_font;var fs:=maxi(17,receiver_font_size)
	var bh:=maxf(48,touch_height)
	var header_bottom:=maxf(float(fs+14),maxf(touch_height,fs+14.)+10)
	var control_top:=header_bottom
	draw_rect(Rect2(Vector2.ZERO,size),Color("07151d"));draw_rect(Rect2(Vector2.ZERO,size),Color("6b9d9f"),false,1)
	var cfg=Photo.settings(sim,uid);var op=Photo.optics(sim,uid)
	var bw:=maxf(bh+4,fs*6.0)
	var specs:Array=[["TIGHT" if cfg.mode=="tight" else "WIDE",{"mode":"wide" if cfg.mode=="tight" else "tight"}]]
	if op.flash:specs.append(["FLASH %d"%Photo.flash_left(sim,uid) if cfg.flash else "NO FLASH",{"flash":not cfg.flash}])
	if cfg.mode=="tight":specs.append(["FOCUS",{"cycle_focus":true}])
	var columns=maxi(1,floori((size.x-16)/bw))
	var acc:Dictionary=Photo.peek(sim).acc.get(uid,{})
	var key:="%d:%d"%[uid,int(t.index)]
	if _vm_age>0.2 or key!=_vm_key or _vm.is_empty():
		_vm_key=key;_vm_age=0.0
		_frame=Photo.frame(sim,uid,o,float(acc.get("t",0.0)),true)
		art_lamp_pos=_frame.get("pos",sim.units[uid].pos);art_lamp_aim=float(_frame.get("aim",0));art_lamp_fov=float(_frame.get("fov",0))
		art_lamp_range=float(_frame.get("range",0));art_lamp_unit=uid;art_lamp_band=int(_frame.get("band",-1))
		art_lamp_mission=sim.mission.id;art_lamp_clock=sim.elapsed;art_lamp_source=sim.mission
		_vm=PhotoView.from_frame(_frame,"siren" if o.has("siren") else "site",str(o.get("optical",o.get("site_id",""))),str(o.subject.get("type","")) if o.has("siren") else "")
	var status=Photo.progress_text(sim,uid,o) if live else str(t.get("ctx",{}).get("text",""))
	status=status.split(" "+String.chr(0xb7)+" SHARP")[0]
	status=status.replace(" "+String.chr(0xb7)+" "+Photo.label(o),"")
	var pricing=preload("res://src/simulation/photo_pricing/photo_pricing.gd")
	var readout=pricing.readout(sim,uid,o)
	if not live:
		# The panel leads with one plain next step for the first detail held back (photo_grade/next_step.gd).
		var step:Dictionary=NextStep.read(_frame,readout,Photo.optics(sim,uid),Photo.flash_left(sim,uid))
		if not step.is_empty():status="%s: %s"%[step.label,step.text]
	var lines:Array=[Photo.label(o),status]
	cost_text=""
	if not readout.is_empty():
		lines.append("FILM %d / %d"%[readout.film,readout.cap])
		var heard_prefix:String=PricingTable.TEXT.heard.get_slice("%",0)
		for line in readout.lines:
			# The shutter cost line is never scrolled: it is drawn in fixed lines under the text.
			if str(line.text).begins_with(heard_prefix):cost_text=str(line.text)
			else:lines.append(str(line.text))
		for line in pricing.windows(sim,o,_frame):lines.append(str(line.text))
	lock_text=_lock_note(o,uid,t.get("ctx",{})) if not live else ""
	var since:=time-_filed_at
	var result:Array=_result_lines(readout) if not live and since>=0.0 and since<ShutterTable.RESULT_SECONDS and not _filed.is_empty() else []
	var wide:=size.x-16.
	# Fixed lines under the text: the shutter cost, and the lock note when the header cannot hold it whole.
	var small:=maxi(12,fs-3)
	var fixed_lines:Array=[]
	var forecast:=Shutter.offered(sim,t.get("ctx",{})) and not live
	var forecast_h:=0.
	if forecast:
		forecast_text=_forecast_line(o,float(readout.get("heard",0.0)))
		forecast_h=font.get_multiline_string_size(forecast_text,HORIZONTAL_ALIGNMENT_LEFT,maxf(1.,wide),small,-1,TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE).y+10.
		control_top+=forecast_h
	var stop_top:=control_top+ceili(float(specs.size())/columns)*(bh+4)
	var quality_top:=stop_top+(bh+4 if live else 0.)+8
	var picture_top:=quality_top+fs+24
	var picture:=Rect2(8,picture_top,wide,maxf(20.,size.y-picture_top-fs*2.-22.))
	picture_rect=picture
	quality_rect=Rect2(8,quality_top,wide,fs+18)
	if not cost_text.is_empty():fixed_lines.append([cost_text,ShutterTable.COLORS.weak]) # WP-113: stays first, ahead of the notes below
	# WP-113: before the tap, say a frame would be unusable and why, and what a new frame of an already filed subject adds.
	if not live and Shutter.offered(sim,t.get("ctx",{})):
		var guess:Dictionary=ForecastRule.forecast(_frame,o)
		if not guess.usable:fixed_lines.append([ShutterTable.TEXT.unusable_now%guess.why,ShutterTable.COLORS.refused_text])
		var filed_note:String=ForecastRule.filed_note(o)
		if not filed_note.is_empty():fixed_lines.append([filed_note,ShutterTable.COLORS.weak])
	var fixed_h:=0.0
	for fixed in fixed_lines:fixed_h+=font.get_multiline_string_size(fixed[0],HORIZONTAL_ALIGNMENT_LEFT,wide,fs).y+4.
	# On a short panel the picture keeps a useful height first (ShutterTable.PICTURE_KEEP); when the fixed lines and a line and a half of text do not fit beside it, they join the top of the scrolling text; only then does the picture give way.
	# The shutter cost line is therefore always either drawn whole under the text or the first line of it.
	var cue_height:=ceilf(font.get_height(small))+8.
	var remaining=maxf(1.,size.y-picture_top-16.-cue_height)
	if not fixed_lines.is_empty() and remaining-ShutterTable.PICTURE_KEEP-8.-fixed_h<fs*1.5:
		lines=fixed_lines.map(func(f):return f[0])+lines
		fixed_lines=[];fixed_h=0.0
	var picture_min:=minf(ShutterTable.PICTURE_KEEP,maxf(20.,remaining-fixed_h-8.-fs*1.5))
	picture.size.y=clampf(remaining*.52,picture_min,maxf(picture_min,remaining-fixed_h-8.-fs*3.4))
	picture_rect=picture
	var footer_h:=maxf(1.,size.y-picture.end.y-16.-fixed_h-cue_height)
	footer_label.text="\n".join(result+lines);footer_label.add_theme_font_size_override("font_size",fs)
	footer_rect=Rect2(8,picture.end.y+8,wide,footer_h)
	footer_scroll.position=footer_rect.position;footer_scroll.size=footer_rect.size;footer_scroll.show()
	# The scroll cue has its own reserved footer strip and never covers text.
	var content_h:=font.get_multiline_string_size(footer_label.text,HORIZONTAL_ALIGNMENT_LEFT,wide-16.,fs).y*1.08
	more_text=ShutterTable.TEXT.more if content_h>footer_h else ""
	more_label.visible=not more_text.is_empty()
	if more_label.visible:
		more_label.text=more_text;more_label.add_theme_font_size_override("font_size",small)
		more_label.size=more_label.get_minimum_size();more_label.position=Vector2(footer_rect.position.x,footer_rect.end.y+2.)
	var fixed_y:=footer_rect.end.y+cue_height+4.
	for fixed in fixed_lines:
		draw_multiline_string(font,Vector2(8,fixed_y+font.get_ascent(fs)),fixed[0],HORIZONTAL_ALIGNMENT_LEFT,wide,fs,-1,Color(fixed[1]))
		fixed_y+=font.get_multiline_string_size(fixed[0],HORIZONTAL_ALIGNMENT_LEFT,wide,fs).y+4.
	PhotoView.draw(self,picture,_vm,time,fs)
	if not live and Quality.decorative_enabled("ambient_sea_life",Settings.current.get("quality",Quality.STANDARD)):_draw_ambient_sea_life(picture)
	_draw_quality(quality_rect,fs)
	if not Settings.reduced_motion() and since>=0.0 and since<4.6 and not _filed.is_empty():
		# Shutter: the iris shuts, the lamp pops, then the plate comes up out of the dark.
		if since<0.26:
			var closed:float=sin(PI*since/0.26)
			draw_rect(Rect2(picture.position,Vector2(picture.size.x,picture.size.y*0.5*closed)),Color(0,0,0,0.96))
			draw_rect(Rect2(Vector2(picture.position.x,picture.end.y-picture.size.y*0.5*closed),Vector2(picture.size.x,picture.size.y*0.5*closed)),Color(0,0,0,0.96))
			if since>0.1 and since<0.2:draw_rect(picture,Color(1,1,1,0.55*(1.0-absf(since-0.15)/0.05)))
		else:
			var good:bool=_filed.get("usable",true)
			var inset:=Rect2(picture.position.x+picture.size.x*0.46,picture.position.y+picture.size.y*0.06,picture.size.x*0.52,picture.size.y*0.62)
			var fade:float=clampf((4.6-since)/0.6,0,1)
			draw_rect(inset.grow(4),Color(0.03,0.06,0.07,0.92*fade))
			var model:=PhotoView.from_shot(_filed)
			model["develop"]=clampf((since-0.26)/1.7,0,1);model["labels"]=false
			PhotoView.draw(self,inset,model,since,maxi(10,fs-3))
			draw_rect(inset.grow(4),Color(("e0bf83" if good else "e08a73")).darkened(0.1*(1.0-fade)),false,2)
	_buttons=[]
	art_lamp_strength=float(op.lamp)
	preload("res://src/presentation/art/art_renderer.gd").cache_lamp(art_lamp_fov,art_lamp_range,art_lamp_strength)
	for i in specs.size():
		var spec=specs[i]
		var r:=Rect2(8+(i%columns)*bw,control_top+floori(float(i)/columns)*(bh+4),bw-4,bh)
		draw_rect(r,Color("12333a"));draw_rect(r,Color("8cdcd3") if spec[0]!="NO FLASH" else Color("4a6a6e"),false,1)
		draw_string(font,r.position+Vector2(6,bh*0.7),spec[0],HORIZONTAL_ALIGNMENT_LEFT,r.size.x-8,fs,PHOSPHOR)
		_buttons.append({"rect":r,"args":spec[1]})

	# While the exposure runs, one full-width button ends it; the controls above keep their places.
	stop_rect=Rect2()
	if live:
		stop_rect=Rect2(8,stop_top,size.x-16,bh)
		var stop_ink:=Color(ShutterTable.COLORS.refused_text)
		draw_rect(stop_rect,Color(ShutterTable.COLORS.fill));draw_rect(stop_rect,stop_ink,false,2)
		draw_string(font,stop_rect.position+Vector2(8,bh*.68),ShutterTable.TEXT.stop,HORIZONTAL_ALIGNMENT_LEFT,stop_rect.size.x-16,fs,stop_ink)
	_draw_toggle()
	# WP-10 shutter: same order as the ring's PHOTO, in the header beside FOLD.
	shutter_rect=Rect2();shutter_refusal=""
	if not forecast:forecast_text=""
	var title_x:=10.0;var title_room:=size.x-maxf(touch_height,fs*6.)-30
	if not live and Shutter.offered(sim,t.get("ctx",{})):
		var mirrored:bool=Settings.current.get("mirrored_hud",false)
		shutter_rect=Shutter.rect(size.x,touch_height,fs,toggle_rect,mirrored)
		shutter_refusal=Shutter.refusal_for(sim,t.ctx,_frame.get("rows",[]))
		if shutter_since<0:shutter_since=Time.get_ticks_msec()
		_draw_shutter(shutter_rect,fs)
		title_room-=shutter_rect.size.x+8
		if mirrored:title_x=shutter_rect.end.x+8
		_draw_shutter_forecast(Vector2(8,header_bottom+font.get_ascent(small)+3.),wide,fs,o)
	draw_string(font,Vector2(title_x,fs+6),fit_caption(("EXPOSING" if live else "VIEW")+" / "+Names.UNIT_LETTERS[uid],title_room,fs),HORIZONTAL_ALIGNMENT_LEFT,-1,fs,PHOSPHOR)
	if live:
		var progress:=acquisition_progress(sim)
		draw_rect(Rect2(picture.position.x,picture.end.y-5,picture.size.x,3),Color("25464b"));draw_rect(Rect2(picture.position.x,picture.end.y-5,picture.size.x*progress,3),PHOSPHOR)

func _draw_shutter(r:Rect2,fs:int)->void:
	var ink:=Color(ShutterTable.COLORS.refused if not shutter_refusal.is_empty() else ShutterTable.COLORS.ready)
	draw_rect(r,Color(ShutterTable.COLORS.fill));draw_rect(r,ink,false,2)
	draw_string(ThemeDB.fallback_font,r.position+Vector2(8,r.size.y*.68),ShutterTable.TEXT.label,HORIZONTAL_ALIGNMENT_LEFT,r.size.x-16,fs,ink)
# Beside SHUTTER, before the tap: the frame this exposure would file now, and how far it is heard.
func _forecast_line(o:Dictionary,heard:float)->String:
	if not lock_text.is_empty():return lock_text
	var guess:Dictionary=ForecastRule.forecast(_frame,o)
	var grade:String=ShutterTable.TEXT.forecast%[roundi(float(guess.q)*100),guess.grade] if guess.usable else ShutterTable.TEXT.forecast_none
	return grade+ShutterTable.TEXT.heard%roundi(heard)

func _draw_shutter_forecast(baseline:Vector2,room:float,fs:int,o:Dictionary)->void:
	var guess:Dictionary=ForecastRule.forecast(_frame,o)
	var ink:=Color(ShutterTable.COLORS.refused_text if not lock_text.is_empty() else ShutterTable.COLORS.ready if guess.grade=="A" and guess.usable else ShutterTable.COLORS.weak if guess.usable else ShutterTable.COLORS.refused_text)
	draw_multiline_string(ThemeDB.fallback_font,baseline,forecast_text,HORIZONTAL_ALIGNMENT_LEFT,maxf(1.,room),maxi(12,fs-3),-1,ink,TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE)
# "HOLD 8 s · LOCK IN 6 s" when a Siren's lock on this craft runs out before the exposure the game will ask for ends.
func _lock_note(o:Dictionary,uid:int,ctx:Dictionary)->String:
	if sim==null or not Shutter.offered(sim,ctx):return ""
	for row in ThreatRead.lock_rows(sim):
		if int(row.craft)!=uid:continue
		var hold:float=float(sim._capture_duration(o,uid))
		if hold>float(row.remaining):return ShutterTable.TEXT.lock_outlasts%[ceili(hold),floori(float(row.remaining))]
	return ""
# The filed frame's result, shown above the other text: grade, what resolved, and what a better frame needs.
func _result_lines(readout:Dictionary)->Array:
	var good:bool=_filed.get("usable",true)
	var names:PackedStringArray=[]
	for m in _filed.frame.marks:
		if float(m.q)>0:names.append(str(m.label))
	var q:float=float(_filed.q)
	var lines:Array=[]
	if not good:lines.append(ShutterTable.TEXT.unusable_filed%str(_filed.get("why",ShutterTable.TEXT.unusable_old))) # WP-113: say why
	elif GradeRule.enabled:lines.append(GradeRule.TEXT.panel_filed%[int(_filed.id),roundi(q*100),GradeRule.letter(q)])
	else:lines.append("FRAME %d FILED · %d%%"%[int(_filed.id),roundi(q*100)])
	lines.append(("RESOLVED " if not names.is_empty() else "NOTHING RESOLVED")+", ".join(names))
	if good and GradeRule.enabled and GradeRule.letter(q)!="A":
		var hint:String=ForecastRule.hint(_frame,readout)
		if not hint.is_empty():lines.append(GradeRule.TEXT.panel_better%hint)
	return lines
func _draw_ambient_sea_life(picture:Rect2)->void:
	# Viewfinder atmosphere only: no species data, collision, chart marks, sonar
	# return, photo finding or archived-frame modification. Olive is not contact cyan.
	var tint=Color("a1a27a",.68)
	for n in 4:
		var x=picture.position.x+picture.size.x*([.10,.19,.82,.90][n])
		var y=picture.position.y+picture.size.y*([.74,.81,.18,.25][n])
		var center=Vector2(x,y)+Vector2(sin(time*1.3+n)*2.,0.)
		draw_colored_polygon(PackedVector2Array([center+Vector2(-6,-2),center+Vector2(2,-3),center+Vector2(7,0),center+Vector2(2,3),center+Vector2(-6,2)]),tint)
		draw_colored_polygon(PackedVector2Array([center+Vector2(-5,0),center+Vector2(-10,-3),center+Vector2(-9,3)]),tint)
func _draw_quality(picture:Rect2,fs:int)->void:
	var width=(picture.size.x-24)/2.
	for n in 2:
		var key=["sharp","light"][n];var value=clampf(float(_frame.get(key,0)),0,1)
		var x=picture.position.x+8+n*(width+8)
		var y=picture.position.y+fs+5
		draw_rect(Rect2(x-4,picture.position.y,width+8,fs+18),Color(.02,.06,.08,.95))
		draw_string(ThemeDB.fallback_font,Vector2(x,y),"%s %d%%"%[["SHARP","LIGHT"][n],roundi(value*100)],HORIZONTAL_ALIGNMENT_LEFT,-1,fs,PHOSPHOR)
		draw_rect(Rect2(x,y+5,width,6),Color("25464b"))
		draw_rect(Rect2(x,y+5,width*value,6),PHOSPHOR)
func _draw() -> void:
	toggle_rect=Rect2()
	_paint_feed()
	toggle_seat.update(Rect2(global_position+toggle_rect.position,toggle_rect.size))
func _paint_feed() -> void:
	if footer_scroll!=null:footer_scroll.hide()
	if more_label!=null:more_label.hide()
	_buttons=[]
	var had_shutter:=shutter_rect.has_area()
	shutter_rect=Rect2();stop_rect=Rect2();lock_text="";cost_text="";more_text=""
	art_lamp_strength=0.0
	if sim==null:return
	var subject:=subject_view()
	if not had_shutter:shutter_since=-1
	if compact:
		draw_rect(Rect2(Vector2.ZERO,size),Color("07151d"));_draw_toggle()
		draw_string(ThemeDB.fallback_font,Vector2(10,receiver_font_size+10),_compact_title(),HORIZONTAL_ALIGNMENT_LEFT,size.x-toggle_rect.size.x-30,receiver_font_size,PHOSPHOR)
		return
	if not subject.is_empty():_draw_photo(subject);return
	if sim.capture_unit<0: return
	var objective=Photo.obj(sim,sim.capture_target)
	var well_site=sim.mission.get("well_revision",0)==1 and (not objective.has("optical") or objective.optical=="well_pattern")
	var progress=acquisition_progress(sim)
	draw_rect(Rect2(Vector2.ZERO,size),Color("07151d")); draw_rect(Rect2(Vector2.ZERO,size),Color("6b9d9f"),false,1)
	var picture=Rect2(8,36,size.x-16,size.y-78)
	draw_rect(picture,Color("102a32"))
	if objective.get("kind","")=="exchange":
		# Live local receiver trace; interpretation plate is retained only after decode.
		var context=sim.blackwater_context(sim.capture_target,sim.capture_unit)
		var trace=PackedVector2Array()
		var center=picture.get_center();var amp=minf(32,picture.size.y*0.2)
		for x in range(0,int(picture.size.x),2):
			var phase=float(x)*0.17+sim.capture_time*5.0
			var envelope=pow(maxf(0,sin(float(x)*0.037)),3)
			trace.append(Vector2(picture.position.x+x,center.y+sin(phase)*envelope*amp))
		draw_polyline(trace,PHOSPHOR,2.0)
		draw_string(ThemeDB.fallback_font,picture.position+Vector2(8,receiver_font_size+5),"REPLY CARRIER · LOCAL" if context.get("source","")=="courier" else ("LOCAL REPLAY" if context.replay>0 else "QUIET RECEPTION"),HORIZONTAL_ALIGNMENT_LEFT,-1,receiver_font_size,PHOSPHOR)
		if not context.settled:draw_string(ThemeDB.fallback_font,picture.position+Vector2(8,picture.size.y-8),"SETTLING · wait for rest",HORIZONTAL_ALIGNMENT_LEFT,-1,receiver_font_size,Color("e0bf83"))
	elif ReceiverScene.applies(sim.mission.id,objective):
		if objective.get("own_origin",false):ReceiverScene.draw_transmitter(self,picture,sim.capture_feedback())
		elif objective.get("site_id","")=="rendezvous" and not preload("res://src/presentation/rendezvous_view.gd").context(sim).is_empty():ReceiverScene.draw_rendezvous(self,picture,preload("res://src/presentation/rendezvous_view.gd").receiver_lines(sim,sim.capture_unit))
		else:ReceiverScene.draw(self,picture,sim.signal_readings(),sim.capture_unit)
	elif well_site:
		_draw_well_site(picture,objective)
	elif objective.has("optical") and optics.has(objective.optical):
		var image=optics[objective.optical]
		var image_size=Vector2(picture.size.x,picture.size.x*9.0/16.0)
		if image_size.y>picture.size.y: image_size=Vector2(picture.size.y*16.0/9.0,picture.size.y)
		draw_texture_rect(image,Rect2(picture.get_center()-image_size/2,image_size),false)
	elif sim.mission.id>=3:
		draw_texture_rect(foundry,Rect2(14,34,size.x-28,size.y-72),false,Color(0.9,1,1))
	else:
		# Magnified image of the same ribbed listening spire seen in bathymetry.
		var center=Vector2(size.x*0.5,size.y*0.5+4)
		draw_colored_polygon(PackedVector2Array([center+Vector2(-84,-53),center+Vector2(55,-68),center+Vector2(83,38),center+Vector2(-60,61)]),Color("243e46"))
		for x in range(-70,65,18):
			draw_colored_polygon(PackedVector2Array([center+Vector2(x,-49),center+Vector2(x+9,-52),center+Vector2(x+26,41),center+Vector2(x+15,44)]),Color("101e28"))
			draw_line(center+Vector2(x+7,-43),center+Vector2(x+22,33),Color("5fc3c7") if x<0 else Color("c29a60"),2)
		for y in [-30,0,30]: draw_line(center+Vector2(-66,y+9),center+Vector2(65,y-6),Color("647e84"),3)
		draw_circle(center+Vector2(-8,-8),28,Color("091b23")); draw_arc(center+Vector2(-8,-8),22,0,TAU,48,Color("d1a25d"),3)
		for k in 12:
			var p=center+Vector2(-8,-8)+Vector2.from_angle(k*TAU/12)*17
			draw_line(p,p.move_toward(center+Vector2(-8,-8),8),Color("a38553"),2)
		# Fine image detail is reserved for the risky optical observation.
		for k in 42:
			var p=center+Vector2((k*37)%137-68,(k*19)%95-47)
			draw_circle(p,0.7,Color("6b888c"))
	for y in range(36,int(size.y-40),4): draw_line(Vector2(8,y),Vector2(size.x-8,y),Color(0,0.02,0.04,0.11),1)
	var font=ThemeDB.fallback_font
	var type=objective.get("kind","")
	var font_size=receiver_font_size if type=="exchange" or well_site or ReceiverScene.applies(sim.mission.id,objective) else 14
	var heading="%s / %s"%[("TRANSMITTER · ANALYTICAL" if objective.get("own_origin",false) else ReceiverScene.title()) if ReceiverScene.applies(sim.mission.id,objective) else "SITE SCHEMATIC" if well_site else ("HYDROPHONES" if type in ["receiver","exchange"] else ("ARCHIVE LINK" if objective.get("kind","")=="uplink" else "OPTICAL")),sim.units[sim.capture_unit].name]
	if ReceiverScene.applies(sim.mission.id,objective):heading=fit_caption(heading,size.x-28,font_size)
	draw_string(font,Vector2(14,24),heading,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,PHOSPHOR)
	var received_name="REPLY CARRIER" if type=="exchange" and sim.blackwater_context(sim.capture_target,sim.capture_unit).get("source","")=="courier" else objective.name
	if ReceiverScene.applies(sim.mission.id,objective):received_name=fit_caption(received_name,size.x-100,font_size)
	draw_string(font,Vector2(14,size.y-24),received_name,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,Color("e0bf83"))
	draw_string(font,Vector2(size.x-68,size.y-24),"%02d%%"%int(progress*100),HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,PHOSPHOR)
	draw_rect(Rect2(12,size.y-12,size.x-24,3),Color("25464b")); draw_rect(Rect2(12,size.y-12,(size.x-24)*progress,3),PHOSPHOR)

func _draw_well_site(picture:Rect2,objective:Dictionary) -> void:
	# Analytical rendering of the ribbed site already shown on the chart.
	# No photograph, received cadence, hidden listener or decoded interpretation.
	var font=ThemeDB.fallback_font;var detail_size=mini(receiver_font_size,16)
	draw_string(font,picture.position+Vector2(12,detail_size+5),"SITE %02d / GEOMETRY"%(sim.capture_target+1),HORIZONTAL_ALIGNMENT_LEFT,-1,detail_size,Color("83b8b9"))
	var center=picture.position+Vector2(picture.size.x*0.27,picture.size.y*0.60)
	var scale=clampf((picture.size.y-46)/100,0.55,1.0)
	draw_rect(Rect2(center-Vector2(37,47)*scale,Vector2(74,94)*scale),Color("25434b"),false,1.5)
	for x in [-26,-8,10,28]:
		draw_line(center+Vector2(x,-42)*scale,center+Vector2(x,40)*scale,Color("4a9298") if x<0 else Color("a88451"),2)
	for y in [-34,-7,20]:draw_line(center+Vector2(-37,y)*scale,center+Vector2(37,y)*scale,Color("3e646d"),1.5)
	draw_circle(center-Vector2(0,20)*scale,14*scale,Color("102832"))
	draw_arc(center-Vector2(0,20)*scale,12*scale,0,TAU,32,Color("cba26b"),2)
	var column=picture.position+Vector2(picture.size.x*0.54,64)
	var distance=sim.units[sim.capture_unit].pos.distance_to(objective.pos)
	draw_string(font,column,"CAMERA RANGE",HORIZONTAL_ALIGNMENT_LEFT,-1,detail_size,Color("83b8b9"))
	draw_string(font,column+Vector2(0,27),"%dm"%roundi(distance),HORIZONTAL_ALIGNMENT_LEFT,-1,detail_size+5,PHOSPHOR)
	draw_string(font,column+Vector2(0,53),"ACQUIRING",HORIZONTAL_ALIGNMENT_LEFT,-1,detail_size,Color("e0bf83"))
