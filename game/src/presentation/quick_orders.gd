extends RefCounted
# Pat, 10 Dec 2026 ("Yes to all", side by side items 1 and 4): a small row of order buttons that stays on the dive screen, as the
# v7 prototype's bar did (reference/original-prototype/sirens_song_prototype_v7.html:85-98). It is an extra fast path; the wheel
# is unchanged. Every button acts on the selected craft, as the wheel does (Quietus is selected when a dive starts).
#  PING SONAR  the wheel's PING SONAR order ("ping"), its words and its greyed state (echo window, depth change).
#  GO SILENT   the wheel's silent order ("silent"), one tap. Its small line shows the sight range the tap gives before it lands,
#              which is what the wheel's two-tap rule exists to show. A drone reads GO LOW PROFILE / GO OPEN, as on the wheel.
#  PHOTO       shown only while the camera has a photo subject in reach: the test the HUD uses to name the camera segment PHOTO,
#              with the context ready (in reach), or a PHOTO beside a charted job (WP-122). A tap is the camera's own press.
# The row sits above the status strip at the chart's bottom corner on the FLEET side (bottom right; bottom left when the HUD is
# mirrored), PING SONAR at the corner. Hidden while a wheel or panel is open, while a decoy or torpedo is aimed and once the dive
# is over. Sizes follow the HUD's touch height and text size. Presentation only: no rule or saved value is touched.
# Seam: MissionHud.setup() calls make(); MissionHud.refresh() calls sync() once the strip is fitted. Revert: set ENABLED=false.
const ENABLED=true
const NAME="QuickOrders"
const GAP=8.
# Inner to outer: PING SONAR sits at the screen's corner.
const Rails=preload("res://src/presentation/chart_label_layout.gd")
const INNER_KEYS=["dock_quietus","dock_drone_a","dock_drone_b","dock_depth","quick_photo","quick_silent","quick_ping","dock_route","dock_tools"]
const KEYS=["quick_photo","quick_silent","quick_ping"]
# Gemini, 12 Dec 2026: one bottom command dock (craft tabs, then orders, PING SONAR at the outer corner).
# Pat, 14 Dec 2026: used only when Settings > BALANCE TESTS > DIVE SCREEN LAYOUT is GEMINI BOTTOM DOCK.
const GEMINI_KEYS=["quick_craft_0","quick_craft_1","quick_craft_2","quick_depth","quick_tools","quick_recall","quick_photo","quick_silent","quick_ping"]
const CRAFT_LABELS=["Q","A","B"]
const ReleaseControls=preload("res://src/presentation/release_controls.gd")
const BalanceToggles=preload("res://src/simulation/balance_toggles.gd")
static func gemini_dock()->bool:return BalanceToggles.choice("test_dive_layout")==2
const UiStyle=preload("res://src/presentation/ui_style.gd")
const Words=preload("res://src/presentation/hud_words.gd")
const FrontendSettings=preload("res://src/presentation/frontend/frontend_settings.gd")
const PhotoContext=preload("res://src/simulation/photo_context.gd")
static func make(hud)->Control:
 var row=Control.new();row.name=NAME;row.mouse_filter=Control.MOUSE_FILTER_IGNORE;row.hide()
 hud.add_child(row)
 var host=hud.host
 var presses={"quick_photo":func():host._primary_action(),"quick_silent":func():host._order("silent"),"quick_ping":func():host._order("ping")}
 for key in KEYS:
  var b:Button=host._button(row,key,presses[key],key)
  b.name=key;b.focus_mode=Control.FOCUS_NONE;b.autowrap_mode=TextServer.AUTOWRAP_OFF
 var fixed={"dock_quietus":func():select(hud,0),"dock_drone_a":func():select(hud,1),"dock_drone_b":func():select(hud,2),"dock_depth":func():toggle(hud,"acoustics"),"dock_route":func():host._order("program"),"dock_tools":func():toggle(hud,"tools")}
 for key in fixed:
  var b:Button=host._button(row,key,fixed[key],key)
  b.name=key;b.hide();b.autowrap_mode=TextServer.AUTOWRAP_OFF
 var gemini={"quick_craft_0":func():host._order("select",{"unit":0}),"quick_craft_1":func():host._order("select",{"unit":1}),"quick_craft_2":func():host._order("select",{"unit":2}),"quick_depth":func():hud.open("acoustics"),"quick_tools":func():hud.open("tools"),"quick_recall":func():ReleaseControls.activate_recall(hud)}
 for key in gemini:
  var b:Button=host._button(row,key,gemini[key],key)
  b.name=key;b.hide();b.focus_mode=Control.FOCUS_NONE;b.autowrap_mode=TextServer.AUTOWRAP_OFF
 return row
static func select(hud,id:int)->void:
 if hud.host.advanced_orders:hud.dismiss()
 hud.host._order("select",{"unit":id})
static func toggle(hud,page:String)->void:
 if hud.host.advanced_orders and (hud.page==page or page=="tools" and hud.page=="field_tools"):hud.dismiss()
 else:hud.open(page,{"kind":"craft","unit":hud.host.sim.selected,"pos":hud.host.sim.units[hud.host.sim.selected].pos})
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
# The row's rectangle in the HUD's coordinates, empty while it is hidden.
static func rect(hud)->Rect2:
 var row=node(hud)
 return Rect2(row.position,row.size) if row!=null and row.visible else Rect2()
static func sync(hud)->void:
 var row=node(hud)
 if row==null:return
 if hud.inner_layout():sync_inner(hud,row);return
 for key in INNER_KEYS+GEMINI_KEYS:
  if key not in KEYS:row.get_node(key).hide()
 if gemini_dock():sync_gemini(hud,row);return
 row.get_node("quick_ping").show();row.get_node("quick_silent").show();row.get_node("quick_photo").disabled=false;row.get_node("quick_silent").disabled=false
 row.visible=shown(hud)
 if not row.visible:return
 var host=hud.host;var sim=host.sim;var u=sim.units[sim.selected]
 var ping:Button=row.get_node("quick_ping");var silent:Button=row.get_node("quick_silent");var photo:Button=row.get_node("quick_photo")
 ping.text=Words.ping_label(sim.Sonar.pulse_cost(sim,sim.selected),sim.selected>0)
 ping.disabled=sim.ping_time>0 or not u.transition.is_empty()
 silent.text=Words.silent_label(sim)+"\n"+Words.silent_state(sim)
 photo.text="PHOTO";photo.visible=photo_in_reach(hud)
 var h:float=hud.touch_height;var scale:float=hud.text_scale
 var font:int=maxi(14,roundi(h*.26*scale));var bw:float=h*1.55*scale;var bh:float=ceilf(h*maxf(1.,scale*.9))
 var buttons:Array=[]
 for key in KEYS:
  var b:Button=row.get_node(key)
  if not b.visible:continue
  hud.plate(b,UiStyle.NORMAL)
  b.add_theme_font_size_override("font_size",font)
  var face=b.get_theme_font("font");var margin:Vector2=b.get_theme_stylebox("normal").get_minimum_size()
  var wide:float=0.
  for line in b.text.split("\n"):wide=maxf(wide,face.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,font).x)
  var tall:float=face.get_multiline_string_size(b.text,HORIZONTAL_ALIGNMENT_CENTER,-1,font).y
  b.custom_minimum_size=Vector2(maxf(bw,ceilf(wide+margin.x+16.)),maxf(bh,ceilf(tall+margin.y+4.)));b.size=b.custom_minimum_size
  buttons.append(b)
 if FrontendSettings.current.get("mirrored_hud",false):buttons.reverse()
 var total:float=0.;var high:float=0.
 for b in buttons:total+=b.size.x;high=maxf(high,b.size.y)
 total+=GAP*maxf(0.,buttons.size()-1)
 var x:float=0.
 for b in buttons:b.position=Vector2(x,high-b.size.y);x+=b.size.x+GAP
 var origin:Vector2=host.ocean.chart_origin();var chart_w:float=host.ocean.chart_width()
 var left:float=origin.x+16. if FrontendSettings.current.get("mirrored_hud",false) else maxf(origin.x+16.,origin.x+chart_w-16.-total)
 row.size=Vector2(total,high);row.position=Vector2(left,hud.intent.position.y-GAP-high)
 row.move_to_front()

static func fixed_header(hud)->void:
 var host=hud.host
 var hunt:Button=hud.get_meta("hunt_meter_button",null) if hud.has_meta("hunt_meter_button") else null
 var items=[host.pause_button,host.speed_button,hud.get_node("AirChip"),hunt,hud.get_node("MenuChip")]
 var height:=Rails.touch_row(hud.touch_height,hud.text_scale)
 var width:float=(hud.size.x-24.-4.*GAP)/5.
 host.advanced_button.hide()
 for i in items.size():
  var c:Control=items[i]
  if c==null:continue
  c.autowrap_mode=TextServer.AUTOWRAP_OFF
  c.custom_minimum_size=Vector2.ZERO
  var face:Font=c.get_theme_font("font")
  var font:=maxi(14,roundi(height*.29))
  while font>14 and face.get_string_size(c.text,HORIZONTAL_ALIGNMENT_LEFT,-1,font).x>width-22.:
   font-=1
  c.add_theme_font_size_override("font_size",font)
  c.position=Vector2(12.+i*(width+GAP),12.)
  c.size=Vector2(width,height)
  if not c.visible:c.show()
  if c.get_parent()==hud:c.move_to_front()

static func sync_inner(hud,row:Control)->void:
 var host=hud.host;var sim=host.sim;var unit=sim.units[sim.selected]
 row.visible=host.screen=="mission" and sim.outcome.is_empty()
 if not row.visible:return
 var height:=Rails.touch_row(hud.touch_height,hud.text_scale)
 row.position=Vector2(12.,Rails.dock_top(hud.size.y,hud.touch_height,hud.text_scale))
 row.size=Vector2(hud.size.x-24.,height)
 var keys=INNER_KEYS
 var left:float=(row.size.x-2.*GAP)*.47
 var right:float=row.size.x-2.*GAP-left
 var x:=0.
 var specs=["QUIETUS","DRONE A","DRONE B","DEPTH "+str(sim.Depth.NAMES[unit.band]),"PHOTO","LOUD" if unit.silent else "SILENT","PING","ROUTE","TOOLS"]
 for i in keys.size():
  if i==4:x+=2.*GAP
  var b:Button=row.get_node(keys[i])
  var width:float=(left-3.*GAP)/4. if i<4 else (right-4.*GAP)/5.
  b.visible=true;b.disabled=false
  b.text=specs[i]
  if i<3:
   b.disabled=i>=sim.units.size() or sim.DroneBay.lost(sim.units[i])
  elif i==3:b.disabled=not unit.alive or not unit.transition.is_empty()
  elif i==4:b.disabled=not unit.alive or not photo_in_reach(hud) or host.decoy_armed or host.knock_armed
  elif i==5:b.disabled=not unit.alive
  elif i==6:b.disabled=not unit.alive or sim.ping_time>0 or not unit.transition.is_empty()
  var role:=UiStyle.NORMAL
  if i==sim.selected or (i==8 and host.advanced_orders and hud.page in ["tools","field_tools"]):role=UiStyle.MAIN
  hud.plate(b,role)
  b.custom_minimum_size=Vector2.ZERO;b.size=Vector2(width,height);b.position=Vector2(x,0.)
  var face:=b.get_theme_font("font")
  var font:=maxi(14,roundi(height*.28))
  while font>14 and face.get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,font).x>width-16.:font-=1
  b.add_theme_font_size_override("font_size",font)
  b.size=Vector2(width,height)
  x+=width+GAP
 row.move_to_front()

static func _drone_out(sim,unit_idx:int)->bool:
 if unit_idx<=0 or unit_idx>=sim.units.size():return false
 var u=sim.units[unit_idx]
 return u.alive and not sim.DroneBay.aboard(u) and not sim.DroneBay.lost(u)
# Gemini, 12 Dec 2026: the bottom dock. One row when it fits, two on narrow screens.
static func sync_gemini(hud,row:Control)->void:
 row.get_node("quick_ping").show();row.get_node("quick_silent").show();row.get_node("quick_photo").disabled=false;row.get_node("quick_silent").disabled=false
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
 depth_b.visible=true;depth_b.text="DEPTH\n"+sim.Depth.NAMES[u.band]
 depth_b.disabled=not u.transition.is_empty()
 var tools_b:Button=row.get_node("quick_tools")
 tools_b.text="TOOLS";tools_b.visible=true
 var recall_b:Button=row.get_node("quick_recall")
 recall_b.text="RECALL";recall_b.visible=_drone_out(sim,sim.selected)
 var ping:Button=row.get_node("quick_ping");var silent:Button=row.get_node("quick_silent");var photo:Button=row.get_node("quick_photo")
 ping.text=Words.ping_label(sim.Sonar.pulse_cost(sim,sim.selected),sim.selected>0)
 ping.disabled=sim.ping_time>0 or not u.transition.is_empty()
 silent.text=Words.silent_label(sim)+"\n"+Words.silent_state(sim)
 photo.text="PHOTO";photo.visible=photo_in_reach(hud)
 var h:float=hud.touch_height;var scale:float=hud.text_scale
 var font:int=maxi(14,roundi(h*.25*scale));var bw:float=h*1.35*scale;var craft_w:float=h*1.05*scale;var bh:float=ceilf(h*maxf(1.,scale*.9))
 var buttons:Array=[]
 for key in GEMINI_KEYS:
  var b:Button=row.get_node(key)
  if not b.visible:continue
  var is_craft:bool=key.begins_with("quick_craft_")
  var selected_craft:bool=is_craft and key=="quick_craft_%d"%sim.selected
  hud.plate(b,UiStyle.MAIN if (selected_craft or key=="quick_photo") else UiStyle.NORMAL)
  b.add_theme_font_size_override("font_size",font)
  var face=b.get_theme_font("font");var margin:Vector2=b.get_theme_stylebox("normal").get_minimum_size()
  var wide:float=0.
  for line in b.text.split("\n"):wide=maxf(wide,face.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,font).x)
  var tall:float=face.get_multiline_string_size(b.text,HORIZONTAL_ALIGNMENT_CENTER,-1,font).y
  var min_w:float=craft_w if is_craft else bw
  b.custom_minimum_size=Vector2(maxf(min_w,ceilf(wide+margin.x+14.)),maxf(bh,ceilf(tall+margin.y+4.)));b.size=b.custom_minimum_size
  buttons.append(b)
 var mirrored:bool=FrontendSettings.current.get("mirrored_hud",false)
 if mirrored:buttons.reverse()
 var origin:Vector2=host.ocean.chart_origin();var chart_w:float=host.ocean.chart_width()
 var max_w:float=maxf(200.,chart_w-32.)
 var rows:Array=[[]];var row_w:float=0.
 for b in buttons:
  var add:float=b.size.x+(GAP if not rows.back().is_empty() else 0.)
  if not rows.back().is_empty() and row_w+add>max_w:
   rows.append([b]);row_w=b.size.x
  else:
   rows.back().append(b);row_w+=add
 var total_w:float=0.;var total_h:float=0.;var metrics:Array=[]
 for r in rows:
  var rw:float=0.;var rh:float=0.
  for b in r:rw+=b.size.x;rh=maxf(rh,b.size.y)
  rw+=GAP*maxf(0.,r.size()-1)
  total_w=maxf(total_w,rw);total_h+=rh
  metrics.append({"w":rw,"h":rh})
 total_h+=GAP*maxf(0.,rows.size()-1)
 var y:float=0.
 for idx in rows.size():
  var m:Dictionary=metrics[idx]
  var x:float=0. if mirrored else total_w-m.w
  for b in rows[idx]:
   b.position=Vector2(x,y+m.h-b.size.y);x+=b.size.x+GAP
  y+=m.h+GAP
 var left:float=origin.x+16. if mirrored else maxf(origin.x+16.,origin.x+chart_w-16.-total_w)
 row.size=Vector2(total_w,total_h);row.position=Vector2(left,hud.intent.position.y-GAP-total_h)
 row.move_to_front()
