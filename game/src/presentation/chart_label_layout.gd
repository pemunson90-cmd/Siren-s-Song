extends RefCounted
## Screen-space plate placement. First nudge vertically; try a nearby column
## only if the leader's own column is full. Geometry never affects the world.
# Codex, 11 Dec 2026: the Fold inner-screen layout (side rails, filled chart). Pat, 14 Dec 2026:
# used only when Settings > BALANCE TESTS > DIVE SCREEN LAYOUT is CODEX FOLD RAILS.
static func near_square(view:Vector2)->bool:
 if preload("res://src/simulation/balance_toggles.gd").choice("test_dive_layout")!=1:return false
 return view.y>0.0 and view.x>=view.y and view.x<=view.y*1.25

static func seat(origin:Vector2, extent:Vector2, bounds:Rect2, blocked:Array, gap:float=4.0)->Rect2:
 if not bounds.has_area() or extent.x>bounds.size.x or extent.y>bounds.size.y:return Rect2()
 var from:=origin.clamp(bounds.position,bounds.end-extent)
 var step:=extent.y+gap
 var columns:=[from.x,from.x-extent.x*.72,from.x+extent.x*.72,from.x-extent.x*1.45,from.x+extent.x*1.45]
 for x in columns:
  x=clampf(x,bounds.position.x,bounds.end.x-extent.x)
  for index in [0,-1,1,-2,2,-3,3,-4,4]:
   var y:=clampf(from.y+step*float(index),bounds.position.y,bounds.end.y-extent.y)
   var plate:=Rect2(Vector2(x,y),extent)
   if not blocked.any(func(rect):return plate.grow(gap).intersects(rect)):return plate
 # A busy cluster gets a second vertical pass in the closest clear column.
 for row in range(ceili(bounds.size.y/step)+1):
  for x in [from.x,bounds.position.x,bounds.end.x-extent.x]:
   var plate:=Rect2(Vector2(x,minf(bounds.position.y+row*step,bounds.end.y-extent.y)),extent)
   if not blocked.any(func(rect):return plate.grow(gap).intersects(rect)):return plate
 return Rect2()

# Shared rails for the chart, fixed controls, and anchor-independent trays.
static func touch_row(touch:float, text_scale:float)->float:
 return ceilf(touch*maxf(1.,text_scale*.9))
static func header_bottom(touch:float,text_scale:float)->float:
 return 22.+touch_row(touch,text_scale)
static func dock_top(height:float,touch:float,text_scale:float)->float:
 return height-12.-touch_row(touch,text_scale)
