extends RefCounted
# Unified fixed bottom command dock for the dive screen (Fold 7 touch-first layout).
# Keeps craft switching (Q / A / B) and the core one-tap orders (DEPTH, TOOLS, RECALL,
# PHOTO, GO SILENT, PING SONAR) anchored in one predictable row above the status strip.
# The radial wheel remains unchanged as a secondary context menu.
# Every button acts on the selected craft; no hidden information or enemy tells are added.
# Seam: MissionHud.setup() calls make(); MissionHud.refresh() calls sync() once the strip is fitted.
# Revert: set ENABLED=false to hide the dock.
const ENABLED=true
const NAME="QuickOrders"
const GAP=8.
# Left to right (reversed when mirrored_hud is enabled): craft tabs, then tactical orders,
# with PING SONAR anchored at the outer thumb corner.
const KEYS=["quick_craft_0","quick_craft_1","quick_craft_2","quick_depth","quick_tools","quick_recall","quick_photo","quick_silent","quick_ping"]
const CRAFT_LABELS=["Q","A","B"]
const UiStyle=preload("res://src/presentation/ui_style.gd")
const Words=preload("res://src/presentation/hud_words.gd")
const FrontendSettings=preload("res://src/presentation/frontend/frontend_settings.gd")
const PhotoContext=preload("res://src/simulation/photo_context.gd")
const ReleaseControls=preload("res://src/presentation/release_controls.gd")
static func make(hud)->Control:
 var row=Control.new();row.name=NAME;row.mouse_filter=Control.MOUSE_FILTER_IGNORE;row.hide()
 hud.add_child(row)
 var host=hud.host
 var presses={
  "quick_craft_0":func():host._order("select",{"unit":0}),
  "quick_craft_1":func():host._order("select",{"unit":1}),
  "quick_craft_2":func():host._order("select",{"unit":2}),
  "quick_depth":func():hud.open("acoustics"),
  "quick_tools":func():hud.open("tools"),
  "quick_recall":func():ReleaseControls.activate_recall(hud),
  "quick_photo":func():host._primary_action(),
  "quick_silent":func():host._order("silent"),
  "quick_ping":func():host._order("ping"),
 }
 for key in KEYS:
  var b:Button=host._button(row,key,presses[key],key)
  b.name=key;b.focus_mode=Control.FOCUS_NONE;b.autowrap_mode=TextServer.AUTOWRAP_OFF
 return row
static func node(hud)->Control:
 return hud.get_node_or_null(NAME)
static func shown(hud)->bool:
 var host=hud.host
 if not ENABLED or host.screen!="mission" or host.advanced_orders or host.decoy_armed or host.knock_armed:return false
 var sim=host.sim
 return sim.outcome.is_empty() and sim.units[sim.selected].alive and hud.intent.visible
# The camera's photo subject is in reach (the same test the HUD uses to show PHOTO, plus the context's ready flag).
static func photo_in_reach(hud)->bool:
 var sim=hud.host.sim
 var context:Dictionary=sim.camera_context()
 if PhotoContext.is_photo(sim,context) and context.get("ready",false):return true
 return hud.operation_beside_photo(sim)
static func _drone_out(sim,unit_idx:int)->bool:
 if unit_idx<=0 or unit_idx>=sim.units.size():return false
 var u=sim.units[unit_idx]
 return u.alive and not sim.DroneBay.aboard(u) and not sim.DroneBay.lost(u)
# The row's rectangle in the HUD's coordinates, empty while it is hidden.
static func rect(hud)->Rect2:
 var row=node(hud)
 return Rect2(row.position,row.size) if row!=null and row.visible else Rect2()
static func sync(hud)->void:
 var row=node(hud)
 if row==null:return
 row.visible=shown(hud)
 if not row.visible:return
 var host=hud.host;var sim=host.sim;var u=sim.units[sim.selected]
 for i in 3:
  var cb:Button=row.get_node("quick_craft_%d"%i)
  var valid:bool=i<sim.units.size() and sim.units[i].alive and not (i>0 and sim.DroneBay.lost(sim.units[i]))
  cb.visible=i<sim.units.size()
  cb.disabled=not valid
  var tag:String=CRAFT_LABELS[i]
  if i>0 and valid and sim.DroneBay.aboard(sim.units[i]):tag+="\nBAY"
  elif valid and sim.units[i].band>=0 and sim.units[i].band<sim.Depth.NAMES.size():tag+="\n"+sim.Depth.NAMES[sim.units[i].band].substr(0,4)
  cb.text=tag
 var depth_b:Button=row.get_node("quick_depth")
 depth_b.text="DEPTH\n"+sim.Depth.NAMES[u.band]
 depth_b.disabled=not u.transition.is_empty()
 var tools_b:Button=row.get_node("quick_tools")
 tools_b.text="TOOLS"
 tools_b.visible=true
 var recall_b:Button=row.get_node("quick_recall")
 recall_b.text="RECALL"
 recall_b.visible=_drone_out(sim,sim.selected)
 var ping:Button=row.get_node("quick_ping");var silent:Button=row.get_node("quick_silent");var photo:Button=row.get_node("quick_photo")
 ping.text=Words.ping_label(sim.Sonar.pulse_cost(sim,sim.selected),sim.selected>0)
 ping.disabled=sim.ping_time>0 or not u.transition.is_empty()
 silent.text=Words.silent_label(sim)+"\n"+Words.silent_state(sim)
 photo.text="PHOTO";photo.visible=photo_in_reach(hud)
 var h:float=hud.touch_height;var scale:float=hud.text_scale
 var font:int=maxi(14,roundi(h*.25*scale));var bw:float=h*1.35*scale;var craft_w:float=h*1.05*scale;var bh:float=ceilf(h*maxf(1.,scale*.9))
 var buttons:Array=[]
 for key in KEYS:
  var b:Button=row.get_node(key)
  if not b.visible:continue
  var is_craft:bool=key.begins_with("quick_craft_")
  var selected_craft:bool=is_craft and key=="quick_craft_%d"%sim.selected
  var style:String=UiStyle.MAIN if (selected_craft or key=="quick_photo") else UiStyle.NORMAL
  hud.plate(b,style)
  b.add_theme_font_size_override("font_size",font)
  var face=b.get_theme_font("font");var margin:Vector2=b.get_theme_stylebox("normal").get_minimum_size()
  var wide:float=0.
  for line in b.text.split("\n"):wide=maxf(wide,face.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,font).x)
  var tall:float=face.get_multiline_string_size(b.text,HORIZONTAL_ALIGNMENT_CENTER,-1,font).y
  var min_w:float=craft_w if is_craft else bw
  b.custom_minimum_size=Vector2(maxf(min_w,ceilf(wide+margin.x+14.)),maxf(bh,ceilf(tall+margin.y+4.)));b.size=b.custom_minimum_size
  buttons.append(b)
 if FrontendSettings.current.get("mirrored_hud",false):buttons.reverse()
 var origin:Vector2=host.ocean.chart_origin();var chart_w:float=host.ocean.chart_width()
 var max_w:float=maxf(200.,chart_w-32.)
 # Lay out in 1 row when it fits (Fold 7 inner screen), wrapping cleanly to 2 rows only on very narrow widths.
 var rows:Array=[[]]
 var row_w:float=0.
 for b in buttons:
  var add:float=b.size.x+(GAP if not rows.back().is_empty() else 0.)
  if not rows.back().is_empty() and row_w+add>max_w:
   rows.append([b]);row_w=b.size.x
  else:
   rows.back().append(b);row_w+=add
 var total_w:float=0.;var total_h:float=0.
 var row_metrics:Array=[]
 for r in rows:
  var rw:float=0.;var rh:float=0.
  for b in r:rw+=b.size.x;rh=maxf(rh,b.size.y)
  rw+=GAP*maxf(0.,r.size()-1)
  total_w=maxf(total_w,rw);total_h+=rh
  row_metrics.append({"w":rw,"h":rh})
 total_h+=GAP*maxf(0.,rows.size()-1)
 var y:float=0.
 for idx in rows.size():
  var r:Array=rows[idx];var m:Dictionary=row_metrics[idx]
  var x:float=total_w-m.w if not FrontendSettings.current.get("mirrored_hud",false) else 0.
  for b in r:
   b.position=Vector2(x,y+m.h-b.size.y);x+=b.size.x+GAP
  y+=m.h+GAP
 var left:float=origin.x+16. if FrontendSettings.current.get("mirrored_hud",false) else maxf(origin.x+16.,origin.x+chart_w-16.-total_w)
 row.size=Vector2(total_w,total_h);row.position=Vector2(left,hud.intent.position.y-GAP-total_h)
 row.move_to_front()
