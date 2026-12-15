extends RefCounted
## Sizes and coordinate conversion for new Shelf launches only. Saved geometry
## is authoritative on restore; there is no save migration.
const WorldRegion=preload("res://src/simulation/world_region.gd")
const SIZES=[Vector2(2400,2160),Vector2(2480,2240),Vector2(2560,2320),Vector2(2680,2400),Vector2(2760,2480),Vector2(2880,2560)]
# Split Channel already shipped an expanded map. Retain its two arms and
# depth crossings by using its authored portrait region as the source frame.
const SPLIT_SOURCE=Vector2(2000,2400)
const COVER={
 0:[Rect2(795,1090,128,106),Rect2(1360,1420,120,124)],
 2:[Rect2(435,1470,126,108)],
 4:[Rect2(920,875,120,130),Rect2(1770,1480,112,116)],
 5:[Rect2(835,1520,136,100)]
}
static func world_point(mission:Dictionary,point:Vector2)->Vector2:
 if mission.get("id",-1) not in range(SIZES.size()) or not mission.has("world_size"):return point
 return point*WorldRegion.size_of(mission)/_source_size(mission.id)
static func _source_size(id:int)->Vector2:return SPLIT_SOURCE if id==1 else WorldRegion.LEGACY_SIZE
static func _points(points:Array,scale:Vector2)->Array:
 return points.map(func(point):return point*scale)
static func _rect(area:Rect2,scale:Vector2)->Rect2:
 return Rect2(area.position*scale,area.size*scale)
static func _rocks(rocks:Array,source:Vector2,target:Vector2,id:int)->Array:
 var scale=target/source;var transformed=[]
 for rock in rocks:
  var center:Vector2=rock.get_center()*scale
  var box=Rect2(center-rock.size*.5,rock.size)
  # Keep edge terrain attached to its coast. Clip the authored overhang
  # to the chart without stretching the natural rock footprint.
  if rock.position.x<=0:box.position.x=0
  if rock.position.y<=0:box.position.y=0
  if rock.end.x>=source.x:box.position.x=target.x-rock.size.x
  if rock.end.y>=source.y:box.position.y=target.y-rock.size.y
  transformed.append(box.intersection(Rect2(Vector2.ZERO,target)))
 transformed.append_array(COVER.get(id,[]))
 return transformed
# Pat, 14 Dec 2026: runs only when Settings > BALANCE TESTS > SHELF MAPS is CODEX.
static func apply(mission:Dictionary,id:int)->void:
 if preload("res://src/simulation/balance_toggles.gd").choice("test_shelf_maps")!=1:return
 if id<0 or id>=SIZES.size():return
 var source=_source_size(id);var target:Vector2=SIZES[id];var scale=target/source
 mission["region_revision"]=1;mission["world_size"]=target
 mission["start"]=mission.get("start",Vector2(140,800))*scale
 mission.extraction*=scale
 mission.rocks=_rocks(mission.rocks,source,target,id)
 for layer in mission.get("depth_geometry",{}).values():
  if layer.has("rocks"):layer.rocks=_rocks(layer.rocks,source,target,id)
 for enemy in mission.sirens:
  for key in ["pos","home","goal"]:enemy[key]*=scale
  enemy.patrol_points=_points(enemy.patrol_points,scale)
 if id==3:
  # The recovery sentinel used to spawn against the buoy. Start it farther
  # west in the same deep channel and leave the rest of its circuit intact.
  var sentinel=mission.sirens[1];var berth=Vector2(1130,820)*scale
  sentinel.pos=berth;sentinel.home=berth;sentinel.goal=berth;sentinel.patrol_points[0]=berth
 for objective in mission.objectives+mission.get("photo_hidden",[]):
  objective.pos*=scale
  if objective.has("lead"):objective.lead.off*=scale
  for feature in objective.get("subject",{}).get("features",[]):
   if not feature.has("finding"):continue
   var finding=feature.finding
   for key in ["pos","off"]:
    if finding.get(key) is Vector2:finding[key]*=scale
   if finding.has("pts"):finding.pts=_points(finding.pts,scale)
 for key in ["factory_rect","array_rect"]:
  if mission.has(key):mission[key]=_rect(mission[key],scale)
 if mission.has("structures"):
  mission.structures=mission.structures.map(func(area):return _rect(area,scale))
 for sensor in mission.get("factory_sensors",[]):sensor.pos*=scale
 for front in mission.get("thermal_fronts",[]):front.area=_rect(front.area,scale)
