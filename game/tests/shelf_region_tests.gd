extends SceneTree
const Sim=preload("res://src/simulation/simulation.gd")
const Missions=preload("res://src/campaign/missions.gd")
const World=preload("res://src/simulation/world_region.gd")
const Courier=preload("res://src/simulation/blackwater_courier.gd")
const Departure=preload("res://src/simulation/foundry_departure.gd")
var checks=0
var failures=0
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures+=1;printerr("FAIL ",label)
func _initialize()->void:
 var sizes=[Vector2(2400,2160),Vector2(2480,2240),Vector2(2560,2320),Vector2(2680,2400),Vector2(2760,2480),Vector2(2880,2560)]
 var prior_oxygen=[180.,300.,180.,180.,240.,300.]
 var prior_drone=[180.,240.,150.,180.,180.,240.]
 for id in sizes.size():
  var label="Shelf %d"%id
  check(Missions.Catalog.valid_definition(Missions.Catalog.definition(id)),label+" catalog entry valid")
  var sim=Sim.new();sim.start(id)
  var mission:Dictionary=sim.mission;var size:Vector2=sizes[id];var area=Rect2(Vector2.ZERO,size)
  check(World.size_of(mission)==size and World.valid_dimensions(size) and mission.region_revision==1,label+" uses its explicit, tile-aligned region")
  check(World.valid(sim.snapshot()),label+" launch passes WorldRegion.valid")
  var oxygen:float=mission.endurance.oxygen_seconds/prior_oxygen[id]
  var drone:float=mission.endurance.drone_seconds/prior_drone[id]
  check(oxygen>=1.5 and oxygen<=1.71 and drone>=1.5 and drone<=1.71,label+" scales oxygen and battery reserve by route length")
  check(World.contains(mission.start,size) and World.contains(mission.extraction,size),label+" launch and extraction are in bounds")
  for objective in mission.objectives+mission.get("photo_hidden",[]):
   check(World.contains(objective.pos,size),label+" objective in bounds: "+str(objective.get("name",objective.get("key"))))
  check(not sim.blocked(mission.start,21) and not sim.blocked(mission.extraction,21),label+" buoys have clear Quietus approach clearance")
  var rock_sets=[mission.rocks]
  for geometry in mission.get("depth_geometry",{}).values():rock_sets.append(geometry.rocks)
  for rocks in rock_sets:
   for rock in rocks:
    check(rock.has_area() and World.contains(rock.get_center(),size) and area.encloses(rock),label+" rock has a bounded, non-empty footprint")
  for siren in sim.sirens:
   check(siren.pos.distance_to(mission.start)>=420.0 and siren.pos.distance_to(mission.extraction)>=420.0,label+" initial Siren is at least 420m from both buoys")
   check(siren.patrol_points.all(func(point):return World.contains(point,size)),label+" Siren patrol circuit remains in bounds")
  var restored=Sim.new()
  check(restored.restore(sim.snapshot()) and restored.mission.world_size==size and restored.mission.start==mission.start,label+" active snapshot restores without changing authored geometry")
  if id==2:
   check(Courier.points(mission).front()==mission.objectives[1].pos and Courier.position(Courier.duration(mission),mission)==Courier.points(mission).back(),label+" glider departs the moved REPLY and reaches its moved intake")
   var wreck=sim.snapshot()
   var p=Vector2(1800,1150)
   wreck.mission.objectives[0].captured=true
   wreck.mission.blackwater_delivery.wrecks.blackwater_buffer_1={"pos":p,"packets":[0]}
   check(preload("res://src/simulation/blackwater_delivery.gd").valid(wreck),label+" new-map wreck past legacy edges remains valid")
  if id==3:
   check(Departure.position(Departure.LAUNCH,mission)==mission.objectives[1].pos,label+" deep motor begins at moved launch cradle")
   check(World.contains(Departure.position(Departure.end_time(mission),mission),size),label+" deep motor stays within new chart")
 var old={"mission":{"id":0}}
 check(World.size_of(old.mission)==World.LEGACY_SIZE and World.valid(old),"archive without region fields retains original chart")
 check(Courier.points({"id":2})==Courier.POINTS and Departure.position(Departure.LAUNCH,{"id":3})==Departure.ORIGIN,"archived active routes retain original transit positions")
 var earlier_split={"id":1,"world_size":Vector2(2000,2400),"region_revision":1}
 check(World.size_of(earlier_split)==Vector2(2000,2400),"earlier portrait Split saves retain their explicit chart")
 print("SHELF REGIONS CHECKS ",checks," FAILURES ",failures);quit(1 if failures else 0)
