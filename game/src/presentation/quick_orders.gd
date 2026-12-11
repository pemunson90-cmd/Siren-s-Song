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
const KEYS=["quick_photo","quick_silent","quick_ping"]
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
