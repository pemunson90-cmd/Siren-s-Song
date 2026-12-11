extends RefCounted
# Pat, 10 Dec 2026 ("Yes to all", side by side items 2, 5, 6 and 8a): the feel of moving through water.
# Stern bubbles, a fading wake, spinning screws, two layers of marine snow and a slow idle sway on drones and Sirens.
# Drawing only. It reads craft position, heading, the silent flag and engine speed, writes nothing back to the
# simulation, and draws from its own random stream so the simulation's random numbers are untouched.
# Pools are fixed arrays sized once per dive; nothing is allocated per frame.
# Time comes from sim.elapsed, so everything holds still while the dive is paused.
# LOW EFFECTS: fewer bubbles and one snow layer. Reduced Motion: no bubbles, still screws, no idle sway, snow that
# does not sink or twinkle (it stays fixed in the water, so it still slides past as the craft moves). The wake is a
# trace of the path already travelled and stays under both settings.
const Names=preload("res://src/names.gd")
const Palette=preload("res://src/presentation/accessibility/palette.gd")
const Quality=preload("res://src/presentation/quality/quality_table.gd")
const ArtTable=preload("res://src/presentation/art/art_table.gd")

# Item 2: silent running makes no bubbles, like the v7 prototype (v7.html:310). Set true to let silent running
# leave a thin trickle at SILENT_BUBBLE_RATE of the normal rate instead.
const BUBBLES_WHILE_SILENT:=false
const SILENT_BUBBLE_RATE:=.25
# Item 6: true draws the three original static stern streaks (ocean_view._craft) instead of the wake trail.
const LEGACY_STERN_STREAKS:=false
# Item 8a: true draws the swimming Hunter (confluence_world.draw_hunter); false keeps the static textured silhouette.
const SWIMMING_HUNTER:=true
# Item 5: false turns the marine snow off.
const MARINE_SNOW:=true

const MAX_BUBBLES:=72
const LOW_MAX_BUBBLES:=24
const LOW_BUBBLE_RATE:=.4
# Index 0 is Quietus, index 1 is a drone.
const BUBBLE_MIN_SPEED:=[18.,30.]
const BUBBLE_SPEED_SPAN:=70.
const BUBBLE_INTERVAL_SLOW:=[.12,.2]
const BUBBLE_INTERVAL_FAST:=[.026,.07]
const BUBBLE_RADIUS:=[Vector2(1.1,2.6),Vector2(.6,1.3)]
const BUBBLE_LIFE:=[Vector2(.7,1.3),Vector2(.45,.8)]
const BUBBLE_SPREAD:=[4.,1.6]
const BUBBLE_DRAG:=1.6
const BUBBLE_COLOR:=Color(.74,.95,.92)
const BUBBLE_ALPHA:=.55

const WAKE_POINTS:=20
const WAKE_STEP:=.1
const WAKE_SECONDS:=WAKE_POINTS*WAKE_STEP
const WAKE_JUMP:=40.
const WAKE_WIDTH:=[13.,5.]
const WAKE_COLOR:=Color(.45,.8,.8)
const WAKE_BAND_ALPHA:=.075
const WAKE_CORE_ALPHA:=.26
const WAKE_FULL_SPEED:=85.

# Screw turn rate in radians per second per unit of engine speed: cruise (78) is about 1.5 turns a second.
const SPIN_RATE:=.12
const SCREW_RADIUS:=[8.,3.6]
const SCREW_BLADES:=[5,3]
const SCREW_WIDTH:=[2.,1.2]
const SCREW_BRONZE:=Color("a08c5c")
const SCREW_SHADOW:=Color("4c4430")

# Two snow layers. Layer 0 is far (moves at 0.82 of the water), layer 1 is near (1.3 of the water).
const SNOW_TILE_PX:=[150.,240.]
const SNOW_PER_TILE:=[2,1]
const SNOW_PARALLAX:=[.18,-.3]
const SNOW_SINK:=[4.,9.]
const SNOW_ALPHA:=[.24,.38]
const SNOW_LENGTH_PX:=[1.6,2.6]
const SNOW_WIDTH_PX:=[1.4,2.4]
const SNOW_COLOR:=Color(.66,.88,.84)
const SNOW_MAX:=420

const DRONE_SWAY:=.05
const SIREN_SWAY:=.045
const SIREN_BREATHE:=.025

var _sim=null
var _mission_id:=-2
var _clock:=0.0
var _rng:=RandomNumberGenerator.new()
var _count:=0
var _pos:=PackedVector2Array()
var _vel:=PackedVector2Array()
var _age:=PackedFloat32Array()
var _life:=PackedFloat32Array()
var _radius:=PackedFloat32Array()
var _emit:=PackedFloat32Array()
var _spin:=PackedFloat32Array()
var _stern:=PackedFloat32Array()
var _wake_pos:=PackedVector2Array()
var _wake_time:=PackedFloat32Array()
var _wake_strength:=PackedFloat32Array()
var _wake_head:=PackedInt32Array()
var _wake_timer:=PackedFloat32Array()
var _snow_points:=PackedVector2Array()
var _snow_colors:=PackedColorArray()
var _snow_high:=0

func _init()->void:
	_rng.seed=91173
	_pos.resize(MAX_BUBBLES);_vel.resize(MAX_BUBBLES);_age.resize(MAX_BUBBLES);_life.resize(MAX_BUBBLES);_radius.resize(MAX_BUBBLES)
	_snow_points.resize(SNOW_MAX*2);_snow_colors.resize(SNOW_MAX)

static func reduced()->bool:
	return Palette.motion_phase(1.)==0.

# Distance from the craft's centre to its stern, from the drawn frame's own bounds.
static func stern_length(sim,index:int)->float:
	var fittings:Dictionary=sim.mission.get("launch_equipment",{})
	var frame=str(fittings.get("hull","standard")) if index==0 else str(fittings.get("chassis_a" if index==1 else "chassis_b","standard"))
	var key=Names.CRAFT_QUIETUS if index==0 else Names.CRAFT_DRONE_A if index==1 else Names.CRAFT_DRONE_B
	if index==0 and frame in ["quiet","fast"]:key=frame
	elif index>0 and frame in ["scout","heavy","endurance"]:key=frame
	var bounds:Vector2=ArtTable.BOUNDS.get(key,Vector2(66,17) if index==0 else Vector2(22,12))
	return bounds.x

func _reset(sim)->void:
	_sim=sim;_mission_id=int(sim.mission.get("id",-1));_clock=sim.elapsed;_count=0
	var craft:int=sim.units.size()
	_emit.resize(craft);_emit.fill(0.)
	_spin.resize(craft);_spin.fill(0.)
	_stern.resize(craft);_wake_head.resize(craft);_wake_head.fill(0)
	_wake_timer.resize(craft);_wake_timer.fill(0.)
	for i in craft:_stern[i]=stern_length(sim,i)
	_wake_pos.resize(craft*WAKE_POINTS);_wake_time.resize(craft*WAKE_POINTS);_wake_time.fill(-1.)
	_wake_strength.resize(craft*WAKE_POINTS);_wake_strength.fill(0.)

func _engine(sim,u:Dictionary)->float:
	return sim.propulsion_speed(u) if sim.has_method("propulsion_speed") else u.vel.length()

# Called every frame from ocean_view._process. Advances by simulated time only.
func step(sim,tier:String)->void:
	if sim==null or sim.units.is_empty():return
	if not is_same(sim,_sim) or int(sim.mission.get("id",-1))!=_mission_id or sim.elapsed<_clock or sim.units.size()!=_spin.size():_reset(sim)
	var dt:=clampf(sim.elapsed-_clock,0.,.1)
	_clock=sim.elapsed
	if dt<=0.:return
	var still:=reduced()
	var low:=Quality.normalize(tier)==Quality.LOW_EFFECTS
	# Age and move the live bubbles; spent ones are swapped out so the live ones stay packed at the front.
	if still:_count=0
	var n:=0
	while n<_count:
		_age[n]+=dt
		if _age[n]>=_life[n]:
			_count-=1
			_pos[n]=_pos[_count];_vel[n]=_vel[_count];_age[n]=_age[_count];_life[n]=_life[_count];_radius[n]=_radius[_count]
			continue
		_vel[n]*=maxf(0.,1.-BUBBLE_DRAG*dt)
		_pos[n]+=_vel[n]*dt
		n+=1
	var cap:=LOW_MAX_BUBBLES if low else MAX_BUBBLES
	for i in sim.units.size():
		var u:Dictionary=sim.units[i]
		var heading:=Vector2.from_angle(u.angle)
		var stern:Vector2=u.pos-heading*_stern[i]
		# Wake: one stern point every WAKE_STEP seconds, brighter the faster the craft was going.
		_wake_timer[i]+=dt
		if _wake_timer[i]>=WAKE_STEP:
			_wake_timer[i]=0.
			if u.alive:
				var head:int=(_wake_head[i]+1)%WAKE_POINTS;_wake_head[i]=head
				var slot:int=i*WAKE_POINTS+head
				_wake_pos[slot]=stern;_wake_time[slot]=_clock;_wake_strength[slot]=clampf(u.vel.length()/WAKE_FULL_SPEED,0.,1.)
		if not u.alive:continue
		var engine:=_engine(sim,u)
		# Screw: turns with engine speed through the water, stopped when the engines are stopped.
		if not still:_spin[i]=fposmod(_spin[i]+dt*engine*SPIN_RATE,TAU)
		# Bubbles: more and faster with engine speed. Silent running follows BUBBLES_WHILE_SILENT.
		if still:continue
		var kind:int=0 if i==0 else 1
		var rate:=LOW_BUBBLE_RATE if low else 1.
		if u.get("silent",false):
			if not BUBBLES_WHILE_SILENT:_emit[i]=0.;continue
			rate*=SILENT_BUBBLE_RATE
		if engine<BUBBLE_MIN_SPEED[kind]:_emit[i]=0.;continue
		var drive:=clampf((engine-BUBBLE_MIN_SPEED[kind])/BUBBLE_SPEED_SPAN,0.,1.)
		var interval:float=lerpf(BUBBLE_INTERVAL_SLOW[kind],BUBBLE_INTERVAL_FAST[kind],drive)/rate
		_emit[i]+=dt
		while _emit[i]>=interval:
			_emit[i]-=interval
			if _count>=cap:continue
			var side:=heading.orthogonal()
			var spread:float=BUBBLE_SPREAD[kind]
			var radius:Vector2=BUBBLE_RADIUS[kind];var life:Vector2=BUBBLE_LIFE[kind]
			_pos[_count]=stern-heading*_rng.randf_range(0.,3.)+side*_rng.randf_range(-spread,spread)
			_vel[_count]=-heading*(8.+engine*(.25+.35*drive))*_rng.randf_range(.7,1.1)+side*_rng.randf_range(-6.,6.)*(1.+drive)
			_age[_count]=0.;_life[_count]=_rng.randf_range(life.x,life.y)
			_radius[_count]=_rng.randf_range(radius.x,radius.y)*(1.+drive*.35)
			_count+=1

# The craft's idle yaw, in radians, added to its drawn heading. Quietus keeps its heading; drones sway slowly.
func craft_sway(sim,index:int)->float:
	if index==0 or sim==null:return 0.
	var t:=Palette.motion_phase(sim.elapsed)
	return 0. if t==0. else sin(t*1.3+index*2.1)*DRONE_SWAY

# A fresh Siren silhouette's idle yaw and breathing scale. Constant in every state, so it tells the player nothing.
func siren_idle(clock:float,seed_value:int)->Vector3:
	var t:=Palette.motion_phase(clock)
	if t==0.:return Vector3(0.,1.,1.)
	var offset:=float(absi(seed_value*7919)%628)/100.
	var breathe:=sin(t*.6+offset)*SIREN_BREATHE
	return Vector3(sin(t*.9+offset)*SIREN_SWAY,1.+breathe*.5,1.-breathe)

# In the craft's own transform, after the hull is drawn. A screw seen from above: blades sweep across the stern.
func draw_screw(view,sim,index:int)->void:
	if index>=_spin.size() or index>=sim.units.size():return
	var kind:int=0 if index==0 else 1
	var radius:float=SCREW_RADIUS[kind];var blades:int=SCREW_BLADES[kind];var width:float=SCREW_WIDTH[kind]
	var hub:=Vector2(-_stern[index]+(1. if index==0 else .5),0.)
	var turning:=clampf(_engine(sim,sim.units[index])/80.,0.,1.) if not reduced() else 0.
	# A faint disc where the blades blur at speed.
	if turning>.05:view.draw_line(hub+Vector2(0,-radius),hub+Vector2(0,radius),Color(SCREW_BRONZE,.25*turning),width*.8)
	for rear in 2:
		var back:=rear==0
		for k in blades:
			var a:float=_spin[index]+k*TAU/blades
			if (cos(a)<0.)!=back:continue
			view.draw_line(hub,hub+Vector2(-cos(a)*radius*.25,sin(a)*radius),SCREW_SHADOW if back else SCREW_BRONZE,width)
	view.draw_circle(hub,width*1.1,SCREW_SHADOW)

# World space, before the craft are drawn: a soft band and a thin core through the last WAKE_SECONDS of stern points.
func draw_wakes(view,sim)->void:
	if LEGACY_STERN_STREAKS or not is_same(sim,_sim) or _wake_time.is_empty():return
	var scale:float=maxf(view.world_scale,.01)
	var contrast:=.4 if Palette.high_contrast() else 1.
	for i in mini(sim.units.size(),_wake_head.size()):
		var u:Dictionary=sim.units[i]
		var kind:int=0 if i==0 else 1
		var prev:Vector2=u.pos-Vector2.from_angle(u.angle)*_stern[i] if u.alive else Vector2.INF
		for n in WAKE_POINTS:
			var slot:int=i*WAKE_POINTS+(_wake_head[i]-n+WAKE_POINTS)%WAKE_POINTS
			var stamped:=_wake_time[slot]
			if stamped<0.:break
			var age:=_clock-stamped
			if age>WAKE_SECONDS:break
			var point:=_wake_pos[slot]
			var fade:=(1.-age/WAKE_SECONDS)*_wake_strength[slot]*contrast
			if prev!=Vector2.INF and fade>.01:
				var gap:=prev.distance_to(point)
				if gap>.5 and gap<WAKE_JUMP:
					view.draw_line(prev,point,Color(WAKE_COLOR,WAKE_BAND_ALPHA*fade),WAKE_WIDTH[kind]*(.35+.65*(1.-age/WAKE_SECONDS)))
					view.draw_line(prev,point,Color(WAKE_COLOR,WAKE_CORE_ALPHA*fade),1.4/scale)
			prev=point

# World space, before the craft are drawn: thin rings that grow and fade.
func draw_bubbles(view,sim)->void:
	if _count==0 or not is_same(sim,_sim):return
	var contrast:=.5 if Palette.high_contrast() else 1.
	for n in _count:
		var life:float=_age[n]/_life[n]
		view.draw_arc(_pos[n],_radius[n]*(1.+life*.8),0.,TAU,10,Color(BUBBLE_COLOR,BUBBLE_ALPHA*(1.-life)*contrast),-1.)

# World space, above the fog and below the craft and labels. Specks are fixed in the water (each layer at its own
# parallax rate), sink slowly and twinkle; tiles are walked over the visible chart only, one batched call per layer.
func draw_snow(view,region:Vector2,clock:float,tier:String)->void:
	if not MARINE_SNOW:return
	var layers:=1 if Quality.normalize(tier)==Quality.LOW_EFFECTS else 2
	var t:=Palette.motion_phase(clock)
	var contrast:=.35 if Palette.high_contrast() else 1.
	var scale:float=maxf(view.world_scale,.01)
	var shown:=Rect2(-view.world_offset/scale,view.size/scale)
	var center:=shown.get_center()
	for layer in layers:
		# Tiles keep one world size per zoom octave, so the specks hold still while the view zooms within it.
		var tile:float=160.*pow(2.,roundf(log(SNOW_TILE_PX[layer]/scale/160.)/log(2.)))
		tile=maxf(tile,40.)
		var shift:Vector2=center*float(SNOW_PARALLAX[layer])
		var low:=Vector2i(((shown.position-shift)/tile).floor())
		var high:=Vector2i(((shown.end-shift)/tile).floor())
		var length:float=SNOW_LENGTH_PX[layer]/scale
		var sink:float=SNOW_SINK[layer]*t
		var per:int=SNOW_PER_TILE[layer]
		var filled:=0
		for y in range(low.y,high.y+1):
			for x in range(low.x,high.x+1):
				for k in per:
					if filled>=SNOW_MAX:break
					var seed_value:int=absi((x*73856093)^(y*19349663)^(k*83492791)^(layer*2654435761))
					var phase:float=float((seed_value/1022117)%628)/100.
					var local:Vector2=Vector2(fposmod(float(seed_value%1009)/1009.*tile+sin(t*.3+phase)*6.,tile),fposmod(float((seed_value/1009)%1013)/1013.*tile+sink,tile))
					var at:Vector2=Vector2(x,y)*tile+local+shift
					if at.x<0. or at.y<0. or at.x>region.x or at.y>region.y:continue
					# Fade at the tile edges so a speck that wraps never pops.
					var edge:float=clampf(minf(minf(local.x,tile-local.x),minf(local.y,tile-local.y))/(tile*.12),0.,1.)
					var alpha:float=SNOW_ALPHA[layer]*edge*(.65+.35*sin(t*1.5+phase*3.))*contrast
					_snow_points[filled*2]=at;_snow_points[filled*2+1]=at+Vector2(0.,length)
					_snow_colors[filled]=Color(SNOW_COLOR,alpha)
					filled+=1
		if filled==0:continue
		# Unused slots are parked as empty, transparent segments so the buffers never resize.
		for rest in range(filled,_snow_high):
			_snow_points[rest*2]=Vector2.ZERO;_snow_points[rest*2+1]=Vector2.ZERO;_snow_colors[rest]=Color(0,0,0,0)
		_snow_high=filled
		view.draw_multiline_colors(_snow_points,_snow_colors,SNOW_WIDTH_PX[layer]/scale)
