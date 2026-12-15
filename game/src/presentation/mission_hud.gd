extends Control
const HuntMeter=preload("res://src/presentation/hunt_meter.gd")
const FrontendSettings=preload("res://src/presentation/frontend/frontend_settings.gd")
const FeatureViews=preload("res://src/presentation/feature_views.gd")
const Shelf=preload("res://src/presentation/shelf_habitat_view.gd")
const Wake=preload("res://src/presentation/wake_crossing_view.gd")
const Operations=preload("res://src/presentation/operation_instruments.gd")
const Equipment=preload("res://src/presentation/equipment_context.gd")
const Expedition=preload("res://src/presentation/expedition_view.gd")
const Recovery=preload("res://src/presentation/module_recovery_view.gd")
const Cache=preload("res://src/presentation/optional_cache_view.gd")
const Rendezvous=preload("res://src/presentation/rendezvous_view.gd")
const WarningChain=preload("res://src/presentation/warning_chain_view.gd")
const Delivery=preload("res://src/presentation/blackwater_delivery_view.gd")
const Recipient=preload("res://src/presentation/warning_recipient_view.gd")
const Concealed=preload("res://src/presentation/concealed_harbour_view.gd")
const Witness=preload("res://src/presentation/witness_evacuation_view.gd")
const CenterLayout=preload("res://src/presentation/radial_layout/center_layout.gd")
const StatusView=preload("res://src/presentation/status_text/status_view.gd")
const AllStop=preload("res://src/simulation/all_stop/all_stop.gd")
const DiveInput=preload("res://src/presentation/dive_input.gd")
const Truthful=preload("res://src/presentation/truthful_commands.gd")
const WorkTask=preload("res://src/presentation/work_task/work_task.gd")
const ReleaseControls=preload("res://src/presentation/release_controls.gd")
const LifeChip=preload("res://src/presentation/life_support_chip.gd")
const AirChip=preload("res://src/presentation/air_chip.gd")  # WP-149
const MenuChip=preload("res://src/presentation/menu_chip.gd")  # WP-158
const QuickOrders=preload("res://src/presentation/quick_orders.gd")  # Pat, 10 Dec 2026 ("Yes to all", side by side items 1 and 4)
const VoiceFeed=preload("res://src/presentation/archive/voice_feed.gd")
const UiStyle=preload("res://src/presentation/ui_style.gd")
const Palette=preload("res://src/presentation/accessibility/palette.gd")
const Words=preload("res://src/presentation/hud_words.gd")
const RouteEnd=preload("res://src/presentation/route_end_notice.gd")
const StripMessage=preload("res://src/presentation/strip_message.gd")
const RouteNotes=preload("res://src/presentation/route_notes.gd")
const NextStep=preload("res://src/presentation/next_step.gd")  # WP-128
const StandingNotes=preload("res://src/presentation/standing_notes.gd")
const SegmentState=preload("res://src/presentation/radial_layout/segment_state.gd")
const LabelLayout=preload("res://src/presentation/chart_label_layout.gd")
# A tap opens an object-owned projection. A separate tap chooses an action.
var host
var blocker:Control
var close_button:Button
var focus_button:Button
var instrument_button:Button
var sonar_waterfall:Control
var instrument_info:Label
var intent:Label
var alarm:Label
var warning_style:StyleBoxFlat
var pressure_style:StyleBoxFlat
var measurement_style:StyleBoxFlat
var sheet_body:VBoxContainer
var sheet_fit_pending=false
var intent_fit_pending=false
var strip_standing=""
var strip_idle=""  # WP-118: the no-orders warning row on the strip ("" when no craft is idle)
var current_message=""
var sheet_scroll:ScrollContainer
var details_return="water"
var sheet_pointers:Dictionary={}
var sheet:PanelContainer
var page="craft"
var subject:Dictionary={}
var center=Vector2.ZERO
var anchor=Vector2.ZERO
# WP-130: the open wheel stays where it opened. The screen spot is taken once, when the wheel opens (or its subject or craft
# changes), and kept while it is open, so a pan or zoom of the chart (the VIEW page's buttons, a pinch) does not drag it.
var anchor_held:=false
var anchor_unit:=-1
var ring_radius=150.
var ring_buttons:Array=[]
var extra:Dictionary={}
var instruments_open=false
var owned_touches:Dictionary={}
var draining_popup=false
var sector_press:Button
# The wheel segment under the finger, or the last one touched: its caption may fill the wheel's centre.
var wheel_focus:Button
var route_end=RouteEnd.new()
var strip_message=StripMessage.new()
# WP-52: the two-tap rule's armed segment and the segments' state lines.
var segments=SegmentState.new()
var popup_gesture=preload("res://src/input/map_gesture.gd").new()
var touch_height=48.
var fleet
var recovery_box:VBoxContainer
var recovery_buttons:Array=[]
var guard
var chart_choice
var contact_card
var hints
var text_scale=1.0
var caption_rects:Array=[]
var caption_texts:Array=[]
var caption_size:=0  # the type size the centre text was last drawn at
var tool_help=preload("res://src/presentation/tool_help/tool_help.gd").new()
var help_return="tools"
var help_text=""
var help_consumed=false
var order_dock:PanelContainer
var order_dock_header:Label
var order_dock_context:Label
var order_dock_scroll:ScrollContainer
var order_dock_commands:VBoxContainer
var dock_pointers:Dictionary={}
var dock_touch=preload("res://src/presentation/touch_scroll.gd").new()
# 119: chosen object work, last work result, and a pending craft/object choice.
var task:Dictionary={}
var task_result:Dictionary={}
var choose_units:Array=[]
var choose_next="object"
var contact_scroll:ScrollContainer
var contact_list:VBoxContainer
var contact_touch=preload("res://src/presentation/touch_scroll.gd").new()
var contact_signature=""
var target_choices:Array=[]
var target_buttons:Array=[]

# All visible hit owners share one chooser, including the selected craft.
func open_targets(choices:Array):
 if choices.is_empty():return
 if choices.size()==1:_open_target(choices[0]);return
 ring_buttons=ring_buttons.filter(func(b):return b not in target_buttons)
 for b in target_buttons:b.free()
 target_buttons.clear();target_choices=choices.duplicate(true)
 for context in target_choices:
  var chosen=context
  var name=host.sim.units[context.unit].name+" · ORDERS" if context.kind=="craft" else str(context.get("name","OBJECT"))
  var b=host._button(self,name,func():_open_target(chosen),"target_%d"%target_buttons.size())
  target_buttons.append(b)
 open("choose",{"kind":"fleet","name":"CHOOSE TARGET","pos":choices[0].pos})
func _open_target(context:Dictionary):
 # UI review B6: a contact choice closes the list and opens the contact card; it is information, not an order.
 if context.kind=="contact":dismiss();contact_card.open(int(context.key));return
 if context.kind=="craft" and context.unit!=host.sim.selected:host._order("select",{"unit":context.unit})
 var next="inspect" if context.get("subkind","")=="concealed" else "habitat" if context.kind=="habitat" else "plant" if context.kind=="plant" else "object" if context.kind=="objective" else "salvage" if context.kind=="salvage" else "fleet" if context.kind=="fleet" else "craft"
 open(next,context)

func setup(owner):
 host=owner;mouse_filter=Control.MOUSE_FILTER_IGNORE
 contact_scroll=ScrollContainer.new();contact_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;add_child(contact_scroll);contact_scroll.hide()
 var contact_bg=StyleBoxFlat.new();contact_bg.bg_color=Color(.025,.055,.07,.97);contact_scroll.add_theme_stylebox_override("panel",contact_bg)
 contact_list=VBoxContainer.new();contact_list.size_flags_horizontal=Control.SIZE_EXPAND_FILL;contact_scroll.add_child(contact_list)
 order_dock=PanelContainer.new();add_child(order_dock);order_dock.hide()
 var dock_body=VBoxContainer.new();order_dock.add_child(dock_body)
 order_dock_header=Label.new();order_dock_header.autowrap_mode=TextServer.AUTOWRAP_WORD;dock_body.add_child(order_dock_header)
 order_dock_scroll=ScrollContainer.new();order_dock_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;order_dock_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;dock_body.add_child(order_dock_scroll)
 order_dock_commands=VBoxContainer.new();order_dock_commands.size_flags_horizontal=Control.SIZE_EXPAND_FILL;order_dock_commands.add_theme_constant_override("separation",8);order_dock_scroll.add_child(order_dock_commands)
 order_dock_context=Label.new();order_dock_context.autowrap_mode=TextServer.AUTOWRAP_WORD;order_dock_commands.add_child(order_dock_context)
 # WP-130: a list that runs on below the dock shows the MORE BELOW chip (scroll_cue.gd, the menus' cue).
 preload("res://src/presentation/scroll_cue.gd").install(owner,order_dock_scroll)
 add_child(tool_help);tool_help.setup(self)
 blocker=Control.new();blocker.mouse_filter=Control.MOUSE_FILTER_STOP;add_child(blocker);blocker.gui_input.connect(_outside)
 for key in host.order_buttons:
  var b=host.order_buttons[key];b.reparent(self);b.set_meta("action",key)
 for i in host.unit_buttons.size():
  var b=host.unit_buttons[i];b.reparent(self);b.set_meta("action",["sub","droneA","droneB"][i]);b.pressed.connect(_selected_craft,CONNECT_DEFERRED)
 host.pause_button.reparent(self);host.pause_button.set_meta("action","pause")
 host.advanced_button.reparent(self);host.advanced_button.set_meta("action","more_orders")
 host.speed_button.reparent(self);host.speed_button.set_meta("action","speed") # WP-120
 host.advanced_button.pressed.disconnect(host._toggle_advanced);host.advanced_button.pressed.connect(func():open("fleet"),CONNECT_DEFERRED)
 for i in host.zoom_buttons.size():
  host.zoom_buttons[i].reparent(self);host.zoom_buttons[i].set_meta("action",["zoom_out","zoom_in","fit"][i])
 focus_button=host._button(self,"FOCUS",host._focus_craft,"focus")
 extra.audio_log=host._button(self,"AUDIO\nLOG",func():_extra("audio_log"),"audio_log")
 close_button=host._button(self,"BACK",_back,"radial_back")
 preload("res://src/presentation/field_tool_view.gd").setup(self)
 Cache.setup(self)
 for entry in [["tools_menu","TOOLS"],["route_menu","ROUTE"],["guard_menu","GUARD"],["inspect","STATUS"],["route_here","ROUTE HERE"],["arrivals","ARRIVALS"],["view_menu","VIEW"],["salvage","RECOVER\n4s AUDIBLE"],["rendezvous_release","RELEASE BERTH\n950m / 6s"]]:
  var key=entry[0];extra[key]=host._button(self,entry[1],func():_extra(key),key)
 extra.recall=host._button(self,"RECALL",func():ReleaseControls.activate_recall(self),"recall")
 extra.deploy=host._button(self,"DEPLOY\nDRONE A",func():ReleaseControls.activate_deploy(self),"deploy")
 extra.all_stop=host._button(self,"ALL STOP",func():host._order("all_stop");open("route"),"all_stop")
 extra.replace_route=host._button(self,Words.TEXT.replace_route,func():guard.replace_route(),"replace_route") # WP-127: the whole-route replace; a water tap only ever adds or sets
 extra.shelf_warn=host._button(self,"LOCAL WARNING\n100m / QUIETUS",func():host._order("shelf_warn",{"site":subject.get("site","")}),"shelf_warn")
 extra.shelf_alarm=host._button(self,"SOUND ALARM\n1200m / ONCE",func():host._order("shelf_alarm"),"shelf_alarm")
 for entry in [["depth_menu",Words.TEXT.depth_menu],["depth_up","SHALLOWER"],["depth_down","DEEPER"],["sonar_sector",Words.arc_label("all")],["sonar_power",Words.power_label("low")],["sonar_emit",Words.ping_label(0.)],["sonar_history",Words.TEXT.history]]:
  var key=entry[0];extra[key]=host._button(self,entry[1],func():_extra(key),key)
 for pair in [["work","REACH WORK"],["recover","RECOVER\nMATERIAL"],["transfer","TRANSFER\nTO QUIETUS"],["service","RESTORE\nSERVICE"],["sever","SEVER\nSPUR"],["vane","RELEASE\nVANE"],["gate","OPEN\nLOCAL GATE"],["withdraw","WITHDRAW\nRECOVERY"],["route","ROUTE TO\nREACH WORK"]]:
  var key="glass_"+pair[0];extra[key]=host._button(self,pair[1],func():_extra(key),key)
 for action in ["work","route","attach","release","east","west","lock_a","lock_b","lock_c","bypass","isolate","service","cooling","cradle","land","reconnect","dismantle","recover"]:
  var key="choir_"+action;var text={"work":"CHOIR WORK","route":"ROUTE TO\nLOCAL WORK","east":"START EAST\nVOYAGE","west":"START WEST\nVOYAGE","attach":"ATTACH\nPHYSICAL TOW","release":"RELEASE\nTOW","recover":"WINCH\nMATERIAL"}.get(action,action.replace("_"," ").to_upper())
  extra[key]=host._button(self,text,func():_extra(key),key)
 for i in 3:
  var unit_key="choose_unit_%d"%i;extra[unit_key]=host._button(self,WorkTask.NAMES[i]+"\nORDERS",func():_extra(unit_key),unit_key)
 extra.choose_object=host._button(self,"OBJECT",func():_extra("choose_object"),"choose_object")
 extra.wake_playback=host._button(self,"PLAY OLD LOOP\nONCE ·15s",func():host._order("wake_playback"),"wake_playback")
 for entry in [["warning_exposed","EXPOSED\nUNGATED COURSE"],["warning_sheltered","SHELTERED\nSERVICE COURSE"],["warning_gate","OPEN SERVICE\n650m / 6s"]]:
  var key=entry[0];extra[key]=host._button(self,entry[1],func():_extra(key),key)
 for entry in [["concealed_attach","ATTACH TOW"],["concealed_release","RELEASE TOW"],["concealed_seat","SEAT HERE"],["concealed_work","WITNESS ACCOUNT"]]:
  var key=entry[0];extra[key]=host._button(self,entry[1],func():_extra(key),key)
 instrument_button=extra.inspect
 # WP-122: a charted operation (LINK, TRANSMIT, FIELD SAMPLE) gets its own segment when a photo subject is also in reach, so PHOTO keeps the camera slot.
 extra.operation=host._button(self,"OPERATE",func():host._order("camera"),"operation_action")
 extra.witness_land=host._button(self,"LAND\nWITNESS",func():host._order("witness_land"),"witness_land")
 for entry in [["blackwater_handoff","TRANSFER\nTO Q"],["blackwater_data","DATA\nTRANSFER"],["blackwater_a","TRANSFER A\nTO QUIETUS"],["blackwater_b","TRANSFER B\nTO QUIETUS"]]:
  var key=entry[0];extra[key]=host._button(self,entry[1],func():_extra(key),key)
 for entry in [["connect","CONNECT\nSHORE"],["disconnect","DISCONNECT"],["backup","START BACKUP\n900m / 6s"],["service","OPEN SERVICE"],["mast","NORTH MAST"],["send","SEND WARNING"]]:
  var key="chain_"+entry[0];extra[key]=host._button(self,entry[1],func():_extra(key),key)
 sheet=PanelContainer.new();add_child(sheet)
 var style=StyleBoxFlat.new();style.bg_color=Color(.018,.055,.075,.94);style.border_color=Color("477b80");style.set_border_width_all(1);style.content_margin_left=18;style.content_margin_right=18;style.content_margin_top=16;style.content_margin_bottom=16;sheet.add_theme_stylebox_override("panel",style)
 measurement_style=StyleBoxFlat.new();measurement_style.bg_color=Color(.018,.055,.075,.92);measurement_style.border_color=Color("477b80");measurement_style.set_border_width_all(1);measurement_style.set_corner_radius_all(8)
 sheet_scroll=ScrollContainer.new();sheet_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;sheet.add_child(sheet_scroll)
 sheet_body=VBoxContainer.new();var body=sheet_body;body.size_flags_horizontal=Control.SIZE_EXPAND_FILL;body.add_theme_constant_override("separation",8);sheet_scroll.add_child(body);body.minimum_size_changed.connect(_schedule_sheet_fit)
 host.title_label.reparent(body);host.title_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 host.detail_label.reparent(body);host.detail_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 sonar_waterfall=preload("res://src/presentation/sonar_history.gd").new();sonar_waterfall.custom_minimum_size=Vector2(220,100);sonar_waterfall.mouse_filter=Control.MOUSE_FILTER_IGNORE;body.add_child(sonar_waterfall);sonar_waterfall.hide()
 instrument_info=host._label(body,"",18);instrument_info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 recovery_box=VBoxContainer.new();recovery_box.add_theme_constant_override("separation",8);body.add_child(recovery_box);recovery_box.hide()
 AirChip.make(self)  # WP-149: always-on time left on air, in the header lane
 MenuChip.make(self)  # WP-158: while paused, a MENU plate beside the air chip
 QuickOrders.make(self)  # Pat, 10 Dec 2026 ("Yes to all", side by side items 1 and 4): PING SONAR, GO SILENT and PHOTO above the strip
 alarm=host._label(self,"",18);alarm.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;alarm.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var alert_style=StyleBoxFlat.new();alert_style.bg_color=Color(.12,.025,.015,.94);alert_style.border_color=Color("b26b52");alert_style.set_border_width_all(1);alert_style.content_margin_left=10;alert_style.content_margin_right=10;alarm.add_theme_stylebox_override("normal",alert_style)
 warning_style=alert_style
 pressure_style=StyleBoxFlat.new();pressure_style.bg_color=Color(0,0,0,0);pressure_style.content_margin_left=10;pressure_style.content_margin_right=10
 intent=host._label(self,"",18);intent.mouse_filter=Control.MOUSE_FILTER_IGNORE;intent.text_overrun_behavior=TextServer.OVERRUN_NO_TRIMMING;intent.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 intent.minimum_size_changed.connect(_schedule_intent_fit)
 fleet=preload("res://src/presentation/fleet_instruments.gd").new();add_child(fleet);fleet.setup(host);host.ocean.fleet_instruments=fleet
 guard=preload("res://src/presentation/order_guard.gd").new();add_child(guard);guard.setup(host)
 chart_choice=preload("res://src/presentation/chart_stop_choice.gd").new();add_child(chart_choice);chart_choice.setup(host)
 contact_card=preload("res://src/presentation/contact_card.gd").new();add_child(contact_card);contact_card.setup(host)
 hints=preload("res://src/presentation/onboarding_hints.gd").new();add_child(hints);hints.setup(host)
func _selected_craft():
 if host.advanced_orders:open("craft",{"kind":"craft","unit":host.sim.selected,"pos":host.sim.units[host.sim.selected].pos})
func open_recovery(destinations:Array):
 for b in recovery_buttons:b.free()
 recovery_buttons.clear()
 for destination in destinations:
  var point:Vector2=destination.pos
  var readiness="FIELD NOTES ONLY" if destination.get("withdrawal",false) else "RECOVERY AVAILABLE" if destination.get("available",false) else "APPROACH · NOT READY"
  var b=host._button(recovery_box,destination.name+"\n"+readiness,func():_recovery_choice(point),"recovery_%d"%recovery_buttons.size())
  # Only popup_gesture may commit a choice; emulated GUI releases can follow a cancelled touch.
  b.mouse_filter=Control.MOUSE_FILTER_IGNORE
  recovery_buttons.append(b)
 open("recovery",{"kind":"craft","unit":host.sim.selected,"pos":host.sim.units[host.sim.selected].pos})
func _recovery_choice(point:Vector2):
 if ReleaseControls.allowed(host,"recovery_chooser"):host._order("route",{"point":point}) # TRAVEL:recovery_chooser
func open(next:String="craft",context:Dictionary={}):
 if next!="choose":target_choices.clear()
 order_dock_scroll.scroll_vertical=0
 tool_help.cancel()
 for id in host.map_gesture.touches:owned_touches[id]=true
 host.map_gesture.cancel();host.knock_press.clear();popup_gesture.cancel();sheet_pointers.clear();sector_press=null;wheel_focus=null;host.knock_armed=false;host.decoy_armed=false;segments.disarm()
 # WP-130: a wheel that is closed, a new context, or the fleet page aims the wheel afresh; a page change on the open wheel does not.
 if not host.advanced_orders or not context.is_empty() or next=="fleet":anchor_held=false
 if not context.is_empty():subject=context
 elif subject.is_empty() or next=="fleet":subject={"kind":"craft","unit":host.sim.selected,"pos":host.sim.units[host.sim.selected].pos}
 var station=WarningChain.station_subject(host.sim,subject) if next=="object" else {}
 if not station.is_empty():next="plant";subject=station
 if subject.get("kind","")=="habitat" and next=="object":next="habitat"
 if next=="object":
  var wake=Wake.subject(host.sim,subject)
  if not wake.is_empty():subject=wake
 if next in ["object","inspect"] and subject.get("subkind","")=="wake_repeater":sheet_scroll.scroll_vertical=0
 page=next;instruments_open=page in ["inspect","signals"]
 if page=="object" and WorkTask.pinnable(subject):task=WorkTask.pin(host.sim,subject)
 if page=="inspect" and subject.get("subkind","")=="concealed":sheet_scroll.scroll_vertical=0
 host.ocean.panel_open=true # WP-141: hold the chart's strip reserve while a panel is open
 host.advanced_orders=true;host._layout()
func dismiss():
 tool_help.cancel()
 draining_popup=not owned_touches.is_empty()
 host.map_gesture.cancel();host.knock_press.clear();popup_gesture.cancel();sheet_pointers.clear();sector_press=null;segments.disarm();host.advanced_orders=false;host.ocean.panel_open=false;instruments_open=false
 page="craft"  # WP-108: a closed wheel forgets its page, so the next craft tap can only open the root
 anchor_held=false  # WP-130
 host._layout()
func _back():
 if page=="field_tools":open("tools");return
 if page=="order_help":
  if help_return=="water":dismiss()
  else:open(help_return)
  return
 if host.knock_armed or host.decoy_armed:host._primary_action();dismiss();return
 if page=="signals":
  if details_return=="water":dismiss()
  else:open(details_return)
 elif page=="view":open("fleet")
 elif page in ["craft","object","fleet","salvage","plant","habitat","recovery","choose"]:dismiss()
 else:open("habitat" if subject.get("kind","")=="habitat" else "plant" if subject.get("kind","")=="plant" else "object" if subject.get("kind","")=="objective" else "salvage" if subject.get("kind","")=="salvage" else "craft")
func _extra(key:String):
 if key.begins_with("choose_unit_"):
  var id=int(key.trim_prefix("choose_unit_"))
  if id!=host.sim.selected:host._order("select",{"unit":id})
  open("craft",{"kind":"craft","unit":id,"pos":host.sim.units[id].pos});return
 if key=="choose_object":open(choose_next,subject);return
 if key=="audio_log":
  help_return="fleet";help_text=host.sound.accessibility.history_text();open("order_help");return
 if key=="choir_work":open("choir");return
 if key=="choir_route":Truthful.route(self,key);return
 if key.begins_with("choir_"):host._order("choir_action",{"action":key.trim_prefix("choir_")});return
 if key=="glass_work":open("glass");return
 if key=="glass_route":Truthful.route(self,key);return
 if key.begins_with("glass_"):
  var args={"action":key.trim_prefix("glass_")}
  if args.action=="transfer":args["carrier"]=host.sim.glass_context().artifact.get("carrier",-1)
  host._order("glass_action",args);return
 if key=="depth_menu":open("acoustics");return
 if key in ["depth_up","depth_down"]:
  host._order("depth",{"band":host.sim.units[host.sim.selected].band+(-1 if key=="depth_up" else 1)})
  if guard!=null and not guard.pending.is_empty():return # WP-169: the depth bar is up (the wheel closed for it); do not reopen the wheel over it
  open(page if page in ["glass","choir"] else "acoustics");return
 if key in ["sonar_sector","sonar_power"]:
  var state=host.sim.sonar
  host._order("sonar_mode",{"sector":("forward" if state.sector=="all" else "all") if key=="sonar_sector" else state.sector,"power":("high" if state.power=="low" else "low") if key=="sonar_power" else state.power});open("acoustics");return
 if key=="sonar_emit":host._order("ping");open("acoustics");return
 if key=="sonar_history":details_return="acoustics";open("inspect",{"subkind":"sonar"});return
 if key=="concealed_work":
  var sites=Concealed.subjects(host.sim)
  if not sites.is_empty():open("inspect",sites[0])
  return
 if key.begins_with("concealed_"):
  host._order("concealed_tow",{"action":subject.get("seat","") if key=="concealed_seat" else key.trim_prefix("concealed_")});return
 if key=="warning_gate":host._order("warning_gate");return
 if key in ["warning_exposed","warning_sheltered"]:host._order("warning_depart",{"course":key.trim_prefix("warning_")});return
 if key.begins_with("chain_"):
  var action=key.trim_prefix("chain_");var retained=subject.duplicate(true)
  if action in ["connect","disconnect","backup"]:host._order("chain_power",{"mode":action})
  elif action in ["service","mast"]:host._order("chain_route",{"output":action});open("plant",retained)
  elif action=="send":host._order("chain_send")
  return
 if key=="arrivals":
  details_return="fleet" if host.advanced_orders else "water"
  open("signals",{"kind":"signals","receiver":-1 if host.advanced_orders else host.sim.selected});return
 if key=="route_here":Truthful.route(self,key);return
 if key=="salvage":host._order("salvage",{"item":subject.item});return
 if key=="rendezvous_release":host._order("rendezvous_release");return
 if key=="blackwater_data":open("delivery");return
 if key in ["blackwater_handoff","blackwater_a","blackwater_b"]:
  host._order("blackwater_handoff",{"carrier":host.sim.selected if key=="blackwater_handoff" else 1 if key=="blackwater_a" else 2});return
 open({"tools_menu":"tools","route_menu":"route","guard_menu":"guard","inspect":"inspect","view_menu":"view"}[key])
func owns_pointer(event) -> bool:
 var draining=draining_popup
 if (host.advanced_orders or draining) and event is InputEventScreenTouch:
  if event.pressed:owned_touches[event.index]=true
  else:owned_touches.erase(event.index)
  if owned_touches.is_empty():draining_popup=false
 if draining and (event is InputEventScreenTouch or event is InputEventScreenDrag or (event is InputEventMouse and event.device==InputEvent.DEVICE_ID_EMULATION)):return true
 return false
func sector_at(point:Vector2) -> Button:
 if has_meta(StatusView.GRID):return null
 if not host.advanced_orders or page in ["inspect","signals","recovery","order_help"] or ring_buttons.is_empty():return null
 var local=StatusView.radial_local(self,point-global_position-center);var distance=local.length()
 if distance<ring_radius-touch_height*.65 or distance>ring_radius+touch_height*.6:return null
 var turn=fposmod(local.angle()+PI/2,TAU)
 var index=posmod(roundi(turn/TAU*ring_buttons.size()),ring_buttons.size())
 return ring_buttons[index]
func plant_button_at(point:Vector2) -> Button:
 for button in ring_buttons:
  if button.get_global_rect().has_point(point):return button
 return sector_at(point)
func recovery_button_at(point:Vector2) -> Button:
 for button in recovery_buttons:
  if button.is_visible_in_tree() and button.get_global_rect().has_point(point):return button
 return null
func witness_button_at(point:Vector2) -> Button:
 if order_dock.visible and not order_dock_scroll.get_global_rect().has_point(point):return null
 # Every projected command has the same tap owner. New actions need no list.
 for button in command_controls():
  if button.is_visible_in_tree() and button.get_global_rect().has_point(point):return button
 return null
func label_at(point:Vector2) -> bool:
 return action_controls().values().any(func(b):return b.get_global_rect().has_point(point) and (not order_dock.visible or b.get_parent()!=order_dock_commands or order_dock_scroll.get_global_rect().has_point(point)))
func popup_input(event) -> bool:
 if order_dock.visible and dock_touch.feed(order_dock_scroll,event,_dock_tap):
  popup_gesture.cancel();tool_help.cancel();return true
 if (event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouse) and hints.blocks(event.position):
  tool_help.cancel();popup_gesture.cancel();sector_press=null;return false
 if help_consumed:
  if event is InputEventScreenTouch and not event.pressed:help_consumed=false
  elif event is InputEventMouseButton and not event.pressed:help_consumed=false
  return true
 if event is InputEventMouse and event.device==InputEvent.DEVICE_ID_EMULATION:return false
 var action={};var point=Vector2.ZERO;var pressed=false;var pointer=-1
 if event is InputEventScreenTouch and event.canceled:
  tool_help.cancel();popup_gesture.cancel();sector_press=null;sheet_pointers.erase(event.index);return true
 if event is InputEventScreenTouch:
  point=event.position;pressed=event.pressed;pointer=event.index
  if pressed and popup_gesture.active() and not popup_gesture.touches.has(event.index):dismiss();return true
  action=popup_gesture.feed("press" if pressed else "release",event.index,point)
 elif event is InputEventScreenDrag:
  point=event.position;pointer=event.index;action=popup_gesture.feed("move",event.index,point)
 elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
  point=event.position;pressed=event.pressed;action=popup_gesture.feed("press" if pressed else "release",-1,point)
 elif event is InputEventMouseMotion and popup_gesture.active():
  point=event.position;action=popup_gesture.feed("move",-1,point)
 if pressed:
  sector_press=witness_button_at(point)
  if sector_press==null:sector_press=recovery_button_at(point) if page=="recovery" else plant_button_at(point) if page=="plant" else null if label_at(point) else sector_at(point)
  if sheet.visible and sheet.get_global_rect().has_point(point) and not label_at(point):sheet_pointers[pointer]=true
  tool_help.arm(self,sector_press)
  if sector_press!=null:wheel_focus=sector_press;queue_redraw()
 if not pressed and (event is InputEventScreenTouch or event is InputEventMouseButton):tool_help.cancel()
 if sheet_pointers.has(pointer):
  if event is InputEventScreenTouch and not event.pressed:sheet_pointers.erase(pointer)
  elif event is InputEventMouseButton and not event.pressed:sheet_pointers.erase(pointer)
  return false
 if action.has("pan") or action.has("zoom"):dismiss();return true
 if action.has("tap") and sector_press!=null:
  var chosen=sector_press;sector_press=null
  var released=witness_button_at(point)
  if released==null:released=recovery_button_at(point) if page=="recovery" else plant_button_at(point) if page=="plant" else sector_at(point)
  if chosen==released:segments.tap(self,chosen)
  return true
 return false
func _dock_tap(start:Vector2,end:Vector2)->void:
 for b in ring_buttons:
  if b.is_visible_in_tree() and b.get_global_rect().has_point(start) and b.get_global_rect().has_point(end):
   segments.tap(self,b);return
func _outside(event):
 if event is InputEventScreenTouch or event is InputEventMouseButton:
  var point=event.position+blocker.global_position
  if label_at(point) or sector_at(point)!=null:return
 # WP-45: a finger arrives as the engine's emulated mouse press first and the touch press second. Only the touch
 # press may close the surface: it has already registered the finger in owned_touches, so dismiss() keeps the rest
 # of this same tap away from the chart. Closing on the emulated press let the touch half order the craft.
 if event is InputEventMouseButton and event.device==InputEvent.DEVICE_ID_EMULATION:return
 if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:dismiss();accept_event();return
 if (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed):
  # WP-104: a press on open chart while a craft's wheel is open closes the wheel and is then an ordinary chart press,
  # so routing is craft, water. Any other open surface still only closes.
  var through:bool=page=="craft" and (event is InputEventScreenTouch or event.button_index==MOUSE_BUTTON_LEFT)
  dismiss();accept_event()
  if through and DiveInput.press_through(host,event,blocker.global_position):
   draining_popup=false
   if event is InputEventScreenTouch:owned_touches.erase(event.index)
func command_controls() -> Array:
 return ReleaseControls.filter(self,_page_controls())
# WP-122: true when a job (a charted operation, an uplink, a listening post) holds the camera context and a different photo
# subject is also ready for this craft. The wheel then shows PHOTO and the job as two segments.
func operation_beside_photo(sim)->bool:
 if object_receiver_index()>=0:return false
 var rule=preload("res://src/simulation/photo_context.gd")
 var held=sim.camera_context()
 if int(held.get("target",-1))<0 or rule.is_photo(sim,held):return false
 var photo=sim.photo_context()
 return rule.is_photo(sim,photo) and photo.get("ready",false) and int(photo.target)!=int(held.target)
func object_receiver_index()->int:
 return WorkTask.receiver_index(host.sim,subject) if host.advanced_orders and page=="object" else -1
func _page_controls() -> Array:
 match page:
  "cache":return Cache.controls(self)
  "choose":return target_buttons if not target_choices.is_empty() else choose_units.map(func(id):return extra["choose_unit_%d"%id])+[extra.choose_object]
  "choir":
   var controls=[]
   for action in host.sim.Choir.actions(host.sim):controls.append(extra["choir_"+action])
   return controls+[extra.choir_route,extra.inspect]
  "glass":
   var a=host.sim.glass_context().artifact;var controls=[]
   if not a.is_empty():controls.append(extra.glass_recover if a.state in ["site","wreck"] else extra.glass_transfer)
   if host.sim.mission.id==15:controls.append(extra.glass_vane)
   if host.sim.mission.id==18:controls.append_array([extra.glass_service,extra.glass_sever])
   if host.sim.mission.id in [18,19]:controls.append(extra.glass_gate)
   return controls+[extra.glass_route,extra.glass_withdraw,extra.inspect]
  "acoustics":return [extra.depth_up,extra.depth_down,extra.sonar_emit,extra.sonar_sector,extra.sonar_power,extra.sonar_history]
  "tools","field_tools":return preload("res://src/presentation/field_tool_view.gd").controls(self)
  "route":return [extra.replace_route,host.order_buttons.hold,host.order_buttons.waypoint_mode,host.order_buttons.home,host.order_buttons.program]+([extra.all_stop] if AllStop.available(host.sim) else [])+([extra.guard_menu] if host.sim.selected==0 else [])
  "guard":return [host.order_buttons.contact_hold,host.order_buttons.wait_drone,host.order_buttons.hold]
  "view":return [focus_button,host.zoom_buttons[2],host.zoom_buttons[1],host.zoom_buttons[0]]
  "fleet":return host.unit_buttons+([extra.arrivals] if Expedition.active(host.sim) else [])+[extra.view_menu,host.order_buttons.menu]+([extra.audio_log] if FrontendSettings.current.get("audio_captions",false) else [])
  "object":
   if subject.get("subkind","")=="choir":return [extra.choir_work,extra.route_here,extra.inspect]
   if subject.get("subkind","")=="glass_work":return [extra.glass_work,extra.route_here,extra.inspect]
   if subject.get("subkind","")=="wake_repeater":return [extra.wake_playback,extra.route_here,extra.inspect]
   if subject.get("subkind","")=="concealed":return ([extra.concealed_seat] if not subject.get("seat","").is_empty() else [extra.concealed_attach,extra.concealed_release])+[extra.route_here,extra.inspect]
   if subject.get("subkind","")=="warning_recipient":return [extra.warning_exposed,extra.warning_sheltered,host.order_buttons.camera,extra.route_here,extra.inspect]
   if subject.get("subkind","")=="warning_gate":return [extra.warning_gate,host.order_buttons.camera,extra.route_here,extra.inspect]
   return ([extra.cache_menu] if subject.get("subkind","")=="corridor" and Cache.applies(host.sim) else [])+([extra.witness_land] if Witness.harbour_subject(host.sim,subject) else [])+([extra.rendezvous_release,extra.route_here,extra.inspect] if subject.get("subkind","")=="berth_control" else ([] if subject.get("subkind","")=="transmission" else [extra.route_here])+([] if subject.get("subkind","") in ["corridor","withdrawal"] else [host.order_buttons.camera])+[extra.inspect,host.order_buttons.program,extra.replace_route])
  "habitat":return ([extra.shelf_alarm] if subject.get("site","")=="alarm" else [extra.shelf_warn])+[extra.route_here,extra.inspect]
  "plant":return ([extra.chain_connect,extra.chain_disconnect,extra.chain_backup] if subject.get("station","")=="inlet" else [extra.chain_service,extra.chain_mast,extra.chain_send])+[extra.route_here,extra.inspect]
  "salvage":return [extra.salvage,extra.route_here,extra.inspect]
  "delivery":return [extra.blackwater_a,extra.blackwater_b,extra.inspect]
  "inspect","signals","recovery","order_help":return []
 var controls=[host.order_buttons.camera,extra.depth_menu,host.order_buttons.silent,host.order_buttons.program,extra.route_menu,extra.tools_menu,extra.guard_menu,extra.inspect]
 if Cache.applies(host.sim):controls.append(extra.cache_menu)
 if host.sim.selected==0 and AllStop.available(host.sim):controls[6]=extra.all_stop
 if not host.sim.choir_context().is_empty():controls.append(extra.choir_work)
 if not host.sim.glass_context().is_empty():controls.append(extra.glass_work)
 if operation_beside_photo(host.sim):controls.append(extra.operation) # WP-122
 if Witness.carries(host.sim,host.sim.selected):controls[0]=extra.witness_land
 if Concealed.status(host.sim).get("known",false):controls.append(extra.concealed_work)
 if not Delivery.status(host.sim).is_empty():
  if host.sim.selected==0:controls.append(extra.blackwater_data)
  elif not host.sim.blackwater_handoff_context(host.sim.selected).packets.is_empty():controls.append(extra.blackwater_handoff)
 return controls
# WP-130: the wheel's own segments are flat (the wedge behind them is the button); the large-text list's rows are real
# buttons (dock_look). One place for the flat look so a segment that returns from the list gets it back.
func flat_look(b:Button):
 var normal=StyleBoxFlat.new();normal.bg_color=Color(0,0,0,0);normal.set_content_margin_all(2)
 var hover=normal.duplicate();hover.bg_color=Color(.2,.62,.65,.14)
 b.add_theme_stylebox_override("normal",normal);b.add_theme_stylebox_override("hover",hover);b.add_theme_stylebox_override("pressed",hover);b.add_theme_stylebox_override("disabled",normal)
 b.remove_theme_stylebox_override("focus")
 for name in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:b.remove_theme_color_override(name)
 b.add_theme_color_override("font_outline_color",Color("041019"));b.add_theme_constant_override("outline_size",3)
 # WP-52: a segment that cannot act reads as dim as the wedge behind it; one that can act keeps the full text colour.
 b.add_theme_color_override("font_disabled_color",UiStyle.DISABLED_TEXT)
 if b.has_meta("dock_look"):b.remove_meta("dock_look")
# WP-130: a row of the large-text list is a button: filled and bordered by the NORMAL role (the filled MAIN role while it is armed
# for its second tap), so it reads as tappable beside the list's plain information lines.
func dock_look(b:Button):
 var role:String=UiStyle.MAIN if segments.is_armed(b) else UiStyle.NORMAL
 UiStyle.apply(b,role)
 b.add_theme_constant_override("outline_size",0 if role==UiStyle.MAIN else 3)
 b.set_meta("dock_look",true)
func layout(bounds:Vector2,h:float):
 # A newly opened page can reuse controls still parented to a hidden dock.
 # Restore both pages before choosing the current radial/dock projection.
 for b in ring_buttons+command_controls()+[close_button]:
  if b!=null and b.get_parent()!=self:b.reparent(self,false)
 order_dock.hide();host.ocean.command_dock_width=0.;host.ocean.command_dock_left=false;host.ocean.status_floor=0.
 bounds=StatusView.content_bounds(self,bounds)
 position=Vector2.ZERO;size=bounds;touch_height=h
 text_scale=FrontendSettings.text_scale()
 var font=maxi(14,roundi(h*.26*text_scale));var bw=h*1.55*text_scale;var bh=ceilf(h*maxf(1.,text_scale*.9))
 # The plate's full wording was fitted at the previous size; at the new base size it would wrap and force the plate
 # taller for good. Refresh composes the full plate again straight after this layout.
 host.pause_button.text=Words.plate_action(host.sim)
 for b in host.order_buttons.values()+host.unit_buttons+extra.values()+target_buttons+[close_button,focus_button,host.pause_button,host.advanced_button,host.speed_button]+host.zoom_buttons:
  b.mouse_filter=Control.MOUSE_FILTER_IGNORE if b in command_controls() else Control.MOUSE_FILTER_STOP
  b.hide();b.custom_minimum_size=Vector2(bw,bh);b.size=Vector2(bw,bh);b.add_theme_font_size_override("font_size",font)
  b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  flat_look(b)
  if b==close_button:dock_look(b)  # WP-156: BACK is a real button (filled and bordered), not bare text
  if b.has_meta(PLATE_KEY):b.remove_meta(PLATE_KEY)
 host.status_label.hide();host.log_label.hide()
 host.pause_button.show();host.pause_button.position=Vector2(12,12);host.pause_button.size=Vector2(bw,bh)
 host.advanced_button.visible=not host.advanced_orders and not inner_layout();host.advanced_button.position=Vector2(bounds.x-bw-12,12);host.advanced_button.size=Vector2(bw,bh)
 if FrontendSettings.current.get("mirrored_hud",false):
  host.pause_button.position.x=bounds.x-bw-12
  host.advanced_button.position.x=12
 # WP-120: the speed control sits against the pause plate, on its inner side, with the plate's height.
 var speed_gap=8.
 # The control is a touch target wide (wider only as its widest word needs) so that it takes little of the header.
 var speed_width=_speed_width(font)
 host.speed_button.show();host.speed_button.custom_minimum_size=Vector2(speed_width,bh);host.speed_button.size=Vector2(speed_width,bh)
 host.speed_button.position=Vector2(host.pause_button.position.x+(-speed_width-speed_gap if host.pause_button.position.x>bounds.x/2. else bw+speed_gap),12)
 AirChip.place(self,font,bh,speed_width)  # WP-149
 MenuChip.place(self,font,bh,speed_width)  # WP-158
 var line_height=ceili(intent.get_theme_font("font").get_height(font))
 intent.position=Vector2(16,bounds.y-line_height*2-14);intent.size=Vector2(bounds.x-32,line_height*2+8);intent.add_theme_font_size_override("font_size",font);intent.custom_minimum_size=Vector2(bounds.x-32,line_height*2+8)
 intent.visible=not host.advanced_orders
 blocker.position=Vector2.ZERO;blocker.size=bounds;blocker.visible=host.advanced_orders
 ring_buttons=command_controls()
 # Reverse side clusters while keeping the top action and readable text upright.
 # The same ordered list drives layout, wedges, fitting and hit testing.
 if FrontendSettings.current.get("mirrored_hud",false) and ring_buttons.size()>1:
  var sides=ring_buttons.slice(1);sides.reverse();ring_buttons=[ring_buttons[0]]+sides
 # WP-130: a held anchor (the wheel is open and nothing re-aimed it) is kept; the clamp below still keeps the wheel on screen.
 if not (host.advanced_orders and anchor_held and anchor_unit==host.sim.selected):
  anchor=host.ocean.screen_position(subject.get("pos",host.sim.units[host.sim.selected].pos))
  anchor_held=host.advanced_orders;anchor_unit=host.sim.selected
 ring_radius=h*2.25*text_scale
 # WP-144: nine segments on the eight-segment radius touch each other, which sent every open wheel into the crowded-wheel re-fit
 # (the wheel jumped away from its craft, and a tap landed between two layouts). The radius grows until no two neighbours overlap.
 var count:=ring_buttons.size()
 if count>8 and not ring_buttons.is_empty():
  var gap:=4.
  var size:Vector2=ring_buttons[0].size
  for step in 80:
   var clear:bool=true
   for i in count:
    var a1:float=-PI/2+TAU*i/count;var a2:float=-PI/2+TAU*(i+1)/count
    var d:Vector2=Vector2.from_angle(a2)*ring_radius-Vector2.from_angle(a1)*ring_radius
    if absf(d.x)<size.x+gap and absf(d.y)<size.y+gap:clear=false;break
   if clear:break
   ring_radius+=4.
 # WP-36: the outermost label rectangles keep EDGE_MARGIN (12 px at 1080p, scaled with the touch height) from the safe area; the wheel moves, the labels do not shrink.
 var edge=Vector2(ring_radius+bw/2.,ring_radius+bh/2.)+Vector2.ONE*edge_margin(h)
 var minimum=Vector2(edge.x,minf(h*3.85*text_scale+20,bounds.y-edge.y))
 # WP-31: the whole wheel stays inside the safe area even when the area is narrower than the wheel.
 center=anchor.clamp(minimum,Vector2(maxf(minimum.x,bounds.x-edge.x),maxf(minimum.y,bounds.y-edge.y)))
 if page in ["inspect","signals","recovery","order_help"]:center=Vector2(bounds.x*.5,bounds.y*.5)
 if host.advanced_orders:
  for i in ring_buttons.size():
   var b=ring_buttons[i];var a=-PI/2+TAU*i/ring_buttons.size()
   b.position=center+Vector2.from_angle(a)*ring_radius-b.size/2;b.show();b.move_to_front()
  close_button.position=CenterLayout.back_rect(center,close_button.size,h,text_scale,ring_buttons).position;close_button.show();close_button.move_to_front()
 recovery_box.visible=host.advanced_orders and page=="recovery"
 for b in recovery_buttons:
  b.custom_minimum_size.y=h;b.add_theme_font_size_override("font_size",font)
 sheet.visible=host.advanced_orders and page in ["inspect","signals","recovery","order_help"]
 if sheet.visible:
  sheet.position=Vector2(maxf(12,center.x-minf(400,bounds.x*.4)),h+24)
  sheet.size=Vector2(minf(800,bounds.x-24),h*2)
  _schedule_sheet_fit()
  close_button.position=Vector2(center.x-h*.775,minf(bounds.y-h-16,sheet.position.y+sheet.size.y+8));sheet.move_to_front();close_button.move_to_front()
 for label in [host.title_label,host.detail_label,instrument_info]:label.add_theme_font_size_override("font_size",font)
 alarm.position=Vector2(bw+32,12);alarm.size=Vector2(maxf(1,bounds.x-h*6.*text_scale-64),h);alarm.add_theme_font_size_override("font_size",font)
 # WP-120: the alarm lane starts after the speed control when that control is on the alarm's side (the plate at the left).
 if host.speed_button.position.x<bounds.x/2.:
  alarm.position.x+=speed_width+speed_gap;alarm.size.x=maxf(1.,alarm.size.x-speed_width-speed_gap)
 # WP-149: the alarm lane also keeps clear of the air chip when the chip is on the alarm's side
 var air=AirChip.node(self)
 if air!=null and AirChip.shown(self):
  if air.position.x<bounds.x/2.:
   var far=alarm.position.x+alarm.size.x;alarm.position.x=maxf(alarm.position.x,air.position.x+air.size.x+speed_gap);alarm.size.x=maxf(1.,far-alarm.position.x)
  else:alarm.size.x=maxf(1.,minf(alarm.size.x,air.position.x-speed_gap-alarm.position.x))
 # WP-158: and clear of the MENU plate's slot (reserved even while hidden, so the lane never moves when time stops)
 var menu_slot:=MenuChip.slot(self)
 if menu_slot.has_area():
  if menu_slot.position.x<bounds.x/2.:
   var far_end=alarm.position.x+alarm.size.x;alarm.position.x=maxf(alarm.position.x,menu_slot.end.x+speed_gap);alarm.size.x=maxf(1.,far_end-alarm.position.x)
  else:alarm.size.x=maxf(1.,minf(alarm.size.x,menu_slot.position.x-speed_gap-alarm.position.x))
 host.pause_button.move_to_front();alarm.move_to_front();refresh();queue_redraw()
# Measure the Label's resolved wrapping, rather than a separate Font estimate.
# Its complete status grows upward; the chart reserves the space beside it.
func _fit_intent():
 if intent==null or not intent.visible or size.x<=0:return
 if inner_layout():
  _fit_inner_note();return
 intent.text=Words.glue_units(intent.text)  # WP-153: a number and its unit never wrap apart
 var font=intent.get_theme_font_size("font_size");var line=ceili(intent.get_theme_font("font").get_height(font))
 var wide=maxf(1.,host.ocean.chart_width()-32)
 intent.custom_minimum_size.x=wide;intent.size.x=wide
 var height=maxf(ceil(intent.get_minimum_size().y)+8.,line*2+8.)
 intent.custom_minimum_size.y=height;intent.size.y=height;intent.position=host.ocean.chart_origin()+Vector2(16,size.y-height-14)
 host.ocean.status_floor=maxf(1.,intent.position.y-12.)
# The Fold has one notice column; cards and craft take priority over a toast.
func _fit_inner_note():
 var floor_y:=LabelLayout.dock_top(size.y,touch_height,text_scale)
 host.ocean.status_floor=floor_y
 if intent.text.is_empty() or host.ocean.first_notice_showing:
  intent.hide();return
 var font_size:=intent.get_theme_font_size("font_size")
 var face:=intent.get_theme_font("font")
 var edge:float=host.ocean.optics_left_edge()
 var width:=minf(size.x*.54,(edge if edge>0. else size.x)-28.)
 var lines:=face.get_multiline_string_size(intent.text,HORIZONTAL_ALIGNMENT_LEFT,maxf(1.,width-16.),font_size)
 var extent:=Vector2(width,ceilf(lines.y+12.))
 var top:float=maxf(left_status_floor(),guard.chart_label_rect().end.y)+10.
 var bounds:=Rect2(12.,top,width,maxf(0.,floor_y-top-12.))
 var blocked:Array=host.ocean.own_craft_rects()+host.ocean.siren_body_rects()+host.ocean.notice_rects
 if host.ocean.goal_marker!=null and host.ocean.goal_marker.visible and host.ocean.goal_marker.info.has("rect"):
  blocked.append(Rect2(host.ocean.goal_marker.info.rect))
 var seat:=LabelLayout.seat(bounds.position,extent,bounds,blocked)
 if not seat.has_area():
  intent.hide();return
 intent.custom_minimum_size=Vector2.ZERO
 intent.position=seat.position;intent.size=seat.size
# WP-83: the strip holds at most two lines. The standing depth hint gives up first (and says nothing the message
# already says); the newest message is never cut.
func _one_strip(message:String)->void:
 var suffix="\n"+strip_standing
 if strip_standing.is_empty() or not intent.text.ends_with(suffix):return
 var font=intent.get_theme_font("font");var font_size=intent.get_theme_font_size("font_size")
 var wide=maxf(1.,host.ocean.chart_width()-32)-8.
 var line=font.get_height(font_size)
 var fits=func(text:String)->bool:return font.get_multiline_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,wide,font_size).y<=line*2.+1.
 intent.text=VoiceFeed.strip_text(intent.text.trim_suffix(suffix),message,strip_standing,fits)
# WP-115 (critic B round 8: the strip reached four lines with repeats, and "has stopped: its route is finished" showed twice).
# The strip says each line once: a line already said (whole, or as the message at the end of the first line) is dropped,
# and the loss line the loss card already shows is dropped while that card is up. At large text the strip holds at most
# UiStyle.STRIP_MAX_LINES_LARGE drawn lines; the lowest-priority (last) lines give way first and none is ever cut.
func _tidy_strip()->void:
 if intent==null or not intent.visible:return
 var lines:Array=Array(intent.text.split("\n"))
 var kept:Array=[]
 var message:String=current_message
 # The loss line the card shows: the head line carries the craft's LOST text first; the card already says it.
 var card:String=preload("res://src/presentation/threat_read/threat_read.gd").loss_card(host.sim)
 if not card.is_empty() and not message.is_empty():
  for row in preload("res://src/presentation/threat_read/threat_read.gd").loss_rows(host.sim):
   if message.begins_with(str(row.text)):
    var rest:String=message.trim_prefix(str(row.text)).strip_edges().trim_prefix("·").strip_edges()
    var head:String=str(lines[0])
    if head.ends_with(message):lines[0]=head.trim_suffix(message).strip_edges().trim_suffix("·").strip_edges()+(" · "+rest if not rest.is_empty() else "")
    message=rest;break
 for n in lines.size():
  var line:String=str(lines[n]);var said:bool=false
  # The standing hint is _one_strip's to drop (it also removes what the message already says); it is left as it is here.
  if n==lines.size()-1 and n>0 and line==strip_standing and not strip_standing.is_empty():kept.append(line);continue
  for earlier in kept:
   if line==earlier or (n>0 and not message.is_empty() and line==message and str(earlier).ends_with(message)):said=true
  if not said and not line.is_empty():kept.append(line)
 var text:String="\n".join(kept)
 if FrontendSettings.text_scale()>=UiStyle.STRIP_LARGE_TEXT:
  var font=intent.get_theme_font("font");var font_size=intent.get_theme_font_size("font_size")
  var wide:float=maxf(1.,host.ocean.chart_width()-32)-8.
  var line_h:float=font.get_height(font_size)
  # The standing hint is left to _one_strip (it gives way first and has its own last resort); other lines drop from the end.
  # WP-118: the no-orders warning is kept like the standing hint: it is the last line to go.
  var tail:String=strip_standing if not strip_standing.is_empty() else strip_idle
  var has_standing:bool=kept.size()>1 and not tail.is_empty() and kept[kept.size()-1]==tail
  while kept.size()>(2 if has_standing else 1) and font.get_multiline_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,wide,font_size).y>line_h*UiStyle.STRIP_MAX_LINES_LARGE+1.:
   kept.remove_at(kept.size()-(2 if has_standing else 1));text="\n".join(kept)
 if text!=intent.text:intent.text=text
# Pat, 10 Dec 2026 ("Yes to all", side by side item 4): the lowest a floating card may reach: the strip's top, or the quick row's top.
func inner_layout()->bool:
 return LabelLayout.near_square(size)
# Fixed rail independent of camera/commands. The real button heights are still
# reserved when they wrap at large accessibility text sizes.
func header_slot_bottom()->float:
 return 12.+ceilf(touch_height*maxf(1.,text_scale*.9))+10.
func header_band_bottom()->float:
 var bottom:=header_slot_bottom()
 if inner_layout():return LabelLayout.header_bottom(touch_height,text_scale)
 for button in [host.pause_button,host.speed_button,host.advanced_button,AirChip.node(self)]:
  if button!=null and button.is_visible_in_tree():bottom=maxf(bottom,button.get_rect().end.y+8.)
 var menu:=MenuChip.slot(self)
 if menu.has_area():bottom=maxf(bottom,menu.end.y+8.)
 return bottom
func left_status_floor()->float:
 var bottom:=header_band_bottom()
 for rect in threat_rects():
  if rect.position.x<size.x*.5:bottom=maxf(bottom,rect.end.y+8.)
 return bottom
func chart_label_bounds()->Rect2:
 var left:float=host.ocean.chart_origin().x
 var top:=header_band_bottom()
 return Rect2(left,top,maxf(0.,host.ocean.chart_width()),maxf(0.,card_floor()-top))
func card_floor()->float:
 if inner_layout():return LabelLayout.dock_top(size.y,touch_height,text_scale)
 var floor_y:float=intent.position.y if intent.visible else size.y
 var row:=QuickOrders.rect(self)
 if row.has_area():floor_y=minf(floor_y,row.position.y)
 return floor_y
func _schedule_intent_fit():
 if intent_fit_pending:return
 intent_fit_pending=true;call_deferred("_resolved_intent_fit")
func _resolved_intent_fit():
 intent_fit_pending=false
 if intent==null or not intent.visible or not is_inside_tree():return
 _fit_intent();host._refresh()
func _schedule_sheet_fit():
 if sheet_fit_pending:return
 sheet_fit_pending=true;call_deferred("_fit_sheet")
func _fit_sheet():
 sheet_fit_pending=false
 if sheet==null or not sheet.visible:return
 var margin=sheet.get_theme_stylebox("panel").get_minimum_size().y
 var maximum=maxf(touch_height*1.5,minf(size.y-touch_height*2-56,touch_height*4.7))
 var height=clampf(sheet_body.get_combined_minimum_size().y+margin,touch_height*1.5,maximum)
 var at=Vector2(sheet.position.x,clampf(center.y-height/2,touch_height+24,size.y-height-touch_height-24))
 if absf(sheet.size.y-height)<.1 and sheet.position.distance_to(at)<.1:return
 sheet.size.y=height;sheet.position=at
 close_button.position=Vector2(center.x-touch_height*.775,sheet.position.y+height+8)
 StatusView.fit_sheet(self)
 _clear_hint_overlap()
 host.call_deferred("_report_targets")
func threat_rects()->Array:
 var rects=host.ocean.contact_readout_rects()
 if contact_scroll.visible:rects.append(contact_scroll.get_rect())
 var warning=host.lock_warning
 if warning!=null and warning.visible:rects.append(warning.banner)
 if alarm.visible:rects.append(alarm.get_rect())
 if inner_layout() and has_meta(HuntMeter.CHIP):
  var hunt=get_meta(HuntMeter.CHIP)
  if is_instance_valid(hunt) and hunt.visible:rects.append(hunt.get_rect())
 var life=LifeChip.rect(self)
 if life.has_area():rects.append(life)
 return rects
# include_life is kept for callers; the life support reading now lives inside the
# pause control and has an empty rectangle, so both values give the same floor.
# WP-50: include_life=false is the wheel's own question (fleet_instruments places the open wheel under this floor).
# A card that sits beside the wheel's columns (the lock card at the far side of a wide screen) cannot cover it, so
# it must not push the whole wheel down until its bottom labels leave the screen; only cards over the wheel count.
func threat_floor(include_life:bool=true)->float:
 var bottom=host.pause_button.get_rect().end.y+12.
 var life=LifeChip.rect(self)
 var beside_wheel=not include_life and host.advanced_orders and not ring_buttons.is_empty()
 var reach=ring_radius+touch_height*1.55*text_scale/2.
 for rect in threat_rects():
  if beside_wheel and (rect.end.x<=center.x-reach or rect.position.x>=center.x+reach):continue
  if include_life or rect!=life:bottom=maxf(bottom,rect.end.y+12.)
 return bottom
func _place_threat_stack():
 # The Hunt chip already owns our pressure estimate; it is not a received threat.
 if not host.advanced_orders and alarm.visible and alarm.text.begins_with("OP PRESSURE") and HuntMeter.Pressure.view(host.sim).active:alarm.hide()
 # The header has a stable lane between the pause and Fleet targets.
 if not inner_layout() and host.advanced_orders and alarm.visible:
  var side=maxf(maxf(host.pause_button.size.x,close_button.size.x),LifeChip.rect(self).size.x)+32.
  # WP-155: the lane also keeps off the speed control and the air chip (the order dock's header carries them too).
  var lo:float=side;var hi:float=size.x-side
  var chips:Array=[host.speed_button]
  var air_chip=AirChip.node(self)
  if air_chip!=null and AirChip.shown(self):chips.append(air_chip)
  for chip in chips:
   if not chip.visible:continue
   if chip.position.x+chip.size.x*.5<size.x*.5:lo=maxf(lo,chip.position.x+chip.size.x+8.)
   else:hi=minf(hi,chip.position.x-8.)
  alarm.position=Vector2(lo,12);alarm.size.x=maxf(1.,hi-lo)
 if inner_layout() and alarm.visible:
  var edge:float=host.ocean.optics_left_edge()
  var width:=minf(size.x*.5,(edge if edge>0. else size.x)-28.)
  alarm.text=alarm.text.get_slice("\n",0).replace(" · "," / ").replace("OP PRESSURE","PRESSURE")
  alarm.position=Vector2(12.,guard.chart_label_rect().end.y+8.)
  alarm.size.x=width
 if alarm.visible:
  var padding:=alarm.get_theme_stylebox("normal").get_minimum_size()
  var inner_width:=maxf(1.,alarm.size.x-padding.x)
  var wrap:=TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE
  var text_height:=alarm.get_theme_font("font").get_multiline_string_size(alarm.text,HORIZONTAL_ALIGNMENT_LEFT,inner_width,alarm.get_theme_font_size("font_size"),-1,wrap).y
  alarm.size.y=ceilf(text_height+padding.y+10.)
  if inner_layout():
   var bound:=Rect2(12.,alarm.position.y,alarm.size.x,maxf(0.,card_floor()-alarm.position.y-12.))
   var avoid:Array=host.ocean.own_craft_rects()+host.ocean.siren_body_rects()+host.ocean.notice_rects
   if host.ocean.goal_marker!=null and host.ocean.goal_marker.visible and host.ocean.goal_marker.info.has("rect"):
    avoid.append(Rect2(host.ocean.goal_marker.info.rect))
   var seat:=LabelLayout.seat(alarm.position,alarm.size,bound,avoid)
   if seat.has_area():alarm.position=seat.position
   else:alarm.hide()
 # Actual header controls reserve their complete 150% rectangles on either hand.
 var header_bottom:=header_band_bottom()
 for control in [host.pause_button,host.advanced_button]:
  if control.visible:header_bottom=maxf(header_bottom,control.get_rect().end.y+8.)
 if host.advanced_orders and not inner_layout():header_bottom=maxf(header_bottom,12.+close_button.size.y+8.)
 var life=LifeChip.rect(self)
 if life.has_area():header_bottom=maxf(header_bottom,life.end.y+8.)
 var warning=host.lock_warning
 var lock_height=warning.banner.size.y+8. if warning!=null and warning.visible else 0.
 # Budget for a full action viewport, Back and container padding. Received rows
 # retain their full text in a touch-owned scroll region when this budget is exceeded.
 var action_height=host.pause_button.size.y
 for button in command_controls():action_height=maxf(action_height,button.get_combined_minimum_size().y)
 var command_room=action_height+120.
 host.ocean.contacts_in_scroll=false
 host.ocean.contact_top=maxf(header_bottom,alarm.get_rect().end.y+8. if alarm.visible else 0.)
 var rows=host.ocean.contact_readout_rects()
 var normal_bottom=host.ocean.contact_top
 for rect in rows:normal_bottom=maxf(normal_bottom,rect.end.y+8.)
 var overflow=(not rows.is_empty() or alarm.visible) and normal_bottom+lock_height>size.y-command_room
 contact_scroll.visible=overflow;host.ocean.contacts_in_scroll=overflow
 var bottom=host.ocean.contact_top
 if overflow:
  var alarm_text=alarm.text if alarm.visible else ""
  alarm.hide();host.ocean.contact_top=header_bottom;bottom=header_bottom
  contact_scroll.position=Vector2(12,bottom)
  contact_scroll.size=Vector2(size.x-36.-(warning.banner.size.x if warning!=null and warning.visible else 0.),minf(size.y*.22,maxf(host.ocean.feedback_font_size+16.,size.y-bottom-command_room)))
  var entries=host.ocean.unstated_entries()
  var lines=entries.map(func(entry):return entry.text)
  # Sonar's received warning or our own pressure estimate is separate from contacts.
  for line in alarm_text.split("\n"):
   if not line.is_empty() and line not in lines:lines.append(line)
  var signature=str([lines,host.ocean.feedback_font_size,contact_scroll.size.x])
  if signature!=contact_signature:
   contact_signature=signature
   for child in contact_list.get_children():child.free()
   var heading=Label.new();heading.text="RECEIVED / PRESSURE - %d - SCROLL"%lines.size();heading.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;heading.add_theme_font_size_override("font_size",host.ocean.feedback_font_size);contact_list.add_child(heading)
   for line in lines:
    var label=Label.new();label.text=line;label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    label.add_theme_font_size_override("font_size",host.ocean.feedback_font_size);label.add_theme_color_override("font_color",Color("ffac8c"));contact_list.add_child(label)
  bottom=contact_scroll.get_rect().end.y+8.;contact_scroll.move_to_front()
  rows=[]
 else:
  for rect in rows:bottom=maxf(bottom,rect.end.y+8.)
 if warning!=null and warning.visible:
  var left_column:bool=inner_layout() and host.ocean.optics_left_edge()>0.
  var beside=Rect2(Vector2(12. if left_column else size.x-warning.banner.size.x-12,host.ocean.contact_top),warning.banner.size)
  var blocks=rows.duplicate()
  if overflow:blocks.append(contact_scroll.get_rect())
  for control in [host.pause_button,host.advanced_button,host.speed_button]: # WP-120
   if control.visible:blocks.append(control.get_rect())
  if alarm.visible:blocks.append(alarm.get_rect())
  if left_column and inner_layout() and has_meta(HuntMeter.CHIP):
   var hunt=get_meta(HuntMeter.CHIP)
   if is_instance_valid(hunt) and hunt.visible:blocks.append(hunt.get_rect())
  for i in blocks.size():
   var below:float=beside.position.y
   for block in blocks:
    if block.grow(8.).intersects(beside):below=maxf(below,block.end.y+8.)
   if below<=beside.position.y:break
   beside.position.y=below
  if not left_column and beside.position.y>host.ocean.contact_top:beside.position.y=maxf(bottom,beside.position.y)
  warning.banner=beside;warning.queue_redraw()

func refresh():
 var sim=host.sim
 preload("res://src/presentation/field_tool_view.gd").refresh(self)
 sonar_waterfall.visible=page=="inspect" and subject.get("subkind","")=="sonar"
 sonar_waterfall.sim=sim;sonar_waterfall.queue_redraw()
 var u=sim.units[sim.selected];var transition=u.transition
 route_end.observe(sim,host)
 # WP-52: ALL STOP keeps its name on the segment; its cost line shows in the wheel's centre once the segment is armed.
 extra.all_stop.text=Words.TEXT.all_stop if Words.needs_confirm("all_stop",sim) else AllStop.label(sim);extra.all_stop.disabled=sim.selected!=0 or not u.alive
 extra.audio_log.disabled=host.sound==null or host.sound.accessibility==null or host.sound.accessibility.history.is_empty();extra.audio_log.tooltip_text=Words.TEXT.audio_log_empty if extra.audio_log.disabled else ""
 extra.depth_up.text="↑ "+sim.Depth.NAMES[maxi(0,u.band-1)];extra.depth_up.disabled=u.band==0 or not transition.is_empty() or (sim.Depth.SurvivorAscent.count(sim.mission,sim.selected)>0 and u.get("ascent_settle",0.)>0)
 extra.depth_down.text="↓ "+sim.Depth.NAMES[mini(2,u.band+1)];extra.depth_down.disabled=u.band==2 or not transition.is_empty()
 extra.sonar_sector.text=Words.arc_label(sim.sonar.sector)
 extra.sonar_power.text=Words.power_label(sim.sonar.power)
 extra.sonar_emit.text=Words.ping_label(sim.Sonar.pulse_cost(sim,sim.selected),sim.selected>0);extra.sonar_emit.disabled=sim.ping_time>0 or not transition.is_empty()  # Pat, 10 Dec 2026 ("Yes to all", side by side item 8b): a drone's cost reads as battery
 # WP-52: a greyed ping says why in the centre when tapped (the reason is read by truthful_commands.gd).
 subject=Concealed.refresh_subject(sim,Recipient.refresh_subject(sim,Rendezvous.refresh_subject(sim,subject)))
 var time_held=sim.paused or host._time_held()
 # The state word alone first: LifeChip.sync below composes the full plate at a size that fits it, so no
 # frame ever wraps the longer wording at the layout's text size and grows the plate for good.
 host.pause_button.text=Words.plate_action(sim,host)
 if not LifeChip.active(self):host.pause_button.text=Words.plate_text(sim,time_held,host)
 plate(host.pause_button,UiStyle.MAIN if time_held else UiStyle.QUIET)
 LifeChip.sync(self)
 _fit_pause_button()
 _sync_speed_button()
 AirChip.sync(self)  # WP-149
 MenuChip.sync(self)  # WP-158
 host.advanced_button.text="FLEET";plate(host.advanced_button,UiStyle.NORMAL)
 focus_button.text="FOLLOW" if host.ocean.chart_camera.mode=="follow" else "FOCUS"
 var current=host.targeting_feedback if not host.targeting_feedback.is_empty() else (Words.TEXT.decoy_strip_marker if host.decoy_marker!=Vector2.INF else "DECOY · TAP CLEAR WATER ≤160m · TAP CANCEL") if host.decoy_armed else "TORPEDO · TAP FRESH CONTACT · TAP CANCEL" if host.knock_armed else RouteNotes.home_step(sim,strip_message.current(sim))  # WP-118: the record is secured and Quietus has no route: say how to send it home
 # WP-128: where the opening tutorial sentence would push the NEXT line off a two-line strip, the sentence (the tip card teaches the same) gives way.
 current_message=current;strip_standing="";strip_idle=""
 intent.text="%s · %s"%[sim.units[sim.selected].name+" · "+sim.Depth.NAMES[sim.units[sim.selected].band],guard.tap_mode_text()]+(" · "+current if not current.is_empty() else "") # WP-127: the tap mode, not the old TAPS switch
 host.title_label.visible=page not in ["signals","recovery","order_help"];host.detail_label.visible=page not in ["signals","recovery","order_help"]
 host.order_buttons.home.text="WITHDRAW" if Expedition.entry(sim) else "EXTRACT"
 extra.route_here.text="PLOT ROUTE" if subject.has("subkind") else "ROUTE HERE"
 ReleaseControls.refresh(self)
 var arrival_rows=Expedition.measurements(sim)
 extra.arrivals.text="ARRIVALS\n%d"%arrival_rows.size()
 extra.arrivals.disabled=arrival_rows.is_empty()
 var sites=host.ocean.observable_sites();var records=sites.filter(func(o):return o.captured).size()
 var summary="KNOWN SITES %d · RECORDED %d"%[sites.size(),records] if Expedition.active(sim) else "RECORDS %d/%d"%[records,sites.size()]
 instrument_info.text=summary+" · DEPTH %dm\n"%sim.mission.depth+"\n".join(host.ocean.acoustic_rows())+"\n"+sim.message
 if subject.get("kind","")=="objective" and subject.get("index",-1)>=0 and subject.index<sites.size():
  var site=sites[subject.index]
  instrument_info.text=site.name+" · "+("RECORDED" if site.captured else "NOT RECORDED")+"\n"+site.get("requirement","")+"\n"+site.get("unit_requirement","")+"\n"+instrument_info.text
 if subject.get("subkind","") in ["corridor","withdrawal"]:instrument_info.text=Expedition.context_detail(sim,subject)+"\n\n"+instrument_info.text
 FeatureViews.build_context(self)
 if page=="signals":instrument_info.text=Expedition.detail(sim,subject.get("receiver",-1))
 var sampling=Equipment.sample_detail(sim)
 if not sampling.is_empty():
  host.order_buttons.camera.text="FIELD\nSAMPLE"
  intent.text=sim.units[sim.selected].name+" · "+sampling
  instrument_info.text+="\n\n"+sampling
 var operation=Operations.action(sim,subject.get("index",-1) if subject.get("kind","")=="objective" else -1)
 host.order_buttons.camera.disabled=false
 if not operation.is_empty():
  host.order_buttons.camera.text=operation.label;host.order_buttons.camera.disabled=not operation.enabled
  instrument_info.text=Operations.detail(sim,operation.target)+"\n\n"+summary+"\n"+"\n".join(host.ocean.acoustic_rows())
  host.detail_label.text=sim.units[sim.selected].name+" · "+("OWN TRANSMITTER" if operation.label=="TRANSMIT" else "LOCAL MACHINERY CONTROL")
  if sim.capture_feedback().unit>=0:intent.text=sim.units[sim.selected].name+" · "+operation.detail.get_slice("\n",0)
 FeatureViews.build_panel(self)
 if (host.knock_armed or host.decoy_armed) and not host.targeting_feedback.is_empty():
  intent.text=sim.units[sim.selected].name+" · "+host.targeting_feedback
 var photographic=sim.camera_context()
 var job_text:String=host.order_buttons.camera.text;var job_off:bool=host.order_buttons.camera.disabled or not photographic.get("ready",false)
 if preload("res://src/simulation/photo_context.gd").is_photo(sim,photographic):
  host.order_buttons.camera.text="PHOTO";host.order_buttons.camera.disabled=false
 # WP-122: PHOTO keeps the camera slot and the job that held the camera (LINK, TRANSMIT, FIELD SAMPLE...) moves to its own segment.
 if operation_beside_photo(sim):
  host.order_buttons.camera.text="PHOTO";host.order_buttons.camera.disabled=false
  extra.operation.text=job_text;extra.operation.disabled=job_off
 # 119: an object's CAMERA works that object only; the main CAMERA never
 # swaps the owner's unfinished chosen task for a different optional job.
 host.order_buttons.camera.tooltip_text=""
 if page=="object" and WorkTask.pinnable(subject):
  host.order_buttons.camera.tooltip_text=WorkTask.object_reason(sim,int(subject.index))
  if object_receiver_index()>=0:
   host.order_buttons.camera.text="LISTEN"
   host.order_buttons.camera.disabled=not host.order_buttons.camera.tooltip_text.is_empty()
  elif int(photographic.get("target",-1))!=int(subject.index):host.order_buttons.camera.disabled=true
 elif page!="object":
  var held=WorkTask.held_reason(sim,task)
  if not held.is_empty():host.order_buttons.camera.disabled=true;host.order_buttons.camera.tooltip_text=held
 for i in 3:extra["choose_unit_%d"%i].disabled=sim.DroneBay.lost(sim.units[i])
 # The full object identity stays in the heading; the choice names its action.
 extra.choose_object.text=WorkTask.choice_name(str(subject.get("name","OBJECT")))+"\nBY "+WorkTask.LETTERS[sim.selected]
 var fitted=Equipment.status(sim)
 if not fitted.is_empty():instrument_info.text+="\n\n"+fitted
 if page=="inspect" and subject.get("kind","") in ["craft","fleet"]:
  instrument_info.text=sim.units[sim.selected].name+"\n"+fleet.status(sim.selected)+"\n\n"+instrument_info.text
 if page=="inspect" and sim.selected==0:
  var correlation=Equipment.correlation_detail(sim)
  if not correlation.is_empty():instrument_info.text+="\n\n"+correlation
 FeatureViews.build_activity(self)
 var reach=sim.glass_context()
 if not reach.is_empty():
  for action in reach.actions:
   var button=extra["glass_"+action];button.disabled=not reach.actions[action].ready;button.tooltip_text=reach.actions[action].reason
  extra.glass_transfer.disabled=reach.artifact.get("state","")!="cargo" or reach.artifact.get("carrier",-1)<1
  extra.glass_withdraw.disabled=sim.selected!=0 or sim.units[0].band!=1 or sim.units[0].pos.distance_to(sim.mission.extraction)>65
  if page=="glass":instrument_info.text=reach.detail+"\n"+sim.message
  elif not reach.artifact.is_empty() and reach.artifact.get("carrier",-1)==sim.selected:instrument_info.text+="\nMATERIAL ABOARD · "+reach.artifact.id+" · recover this carrier"
 if page=="recovery":instrument_info.text="%s · CHOOSE RECOVERY\n%s"%[sim.units[sim.selected].name+" · "+sim.Depth.NAMES[sim.units[sim.selected].band],guard.tap_mode_text()]  # WP-128: the tap mode (WP-127 retired the QUEUE/REPLACE switch)
 FeatureViews.build_badges(self)
 # Water contact readouts own warnings; a popup transfers them above its
 # projection. The quiet top instrument owns only our operation estimate.
 var pressure=sim.recon_feedback()
 var warnings=[]
 for entry in host.ocean.unstated_entries():
  if entry.urgent or (entry.fresh and ("REPORT" in entry.text or "STUNNED" in entry.text)):warnings.append(entry.text)
 host.ocean.warnings_in_hud=host.advanced_orders
 host.ocean.optical_suppressed=host.advanced_orders
 alarm.text="\n".join(warnings) if host.advanced_orders else "OP PRESSURE · %s"%pressure.stage
 alarm.visible=not warnings.is_empty() if host.advanced_orders else pressure.hunt>0
 var received=sim.Sonar.feedback(sim,sim.selected).rows.duplicate();received.reverse()
 for row in received:
  if sim.elapsed-row.time>1.2 or row.classification!=preload("res://src/simulation/sweeper_senses.gd").WARNING:continue
  var bearing=fposmod(rad_to_deg(atan2(row.direction.x,-row.direction.y)),360.)
  var heard="HEARD %s · %03d° · %.1fs"%[preload("res://src/simulation/contact_identity.gd").classification(sim,row),roundi(bearing)%360,sim.elapsed-row.time]
  if host.advanced_orders:alarm.text=(alarm.text+"\n" if alarm.visible else "")+heard
  elif warnings.is_empty():alarm.text=heard
  alarm.visible=true;break
 alarm.add_theme_stylebox_override("normal",warning_style if host.advanced_orders else pressure_style)
 alarm.add_theme_color_override("font_color",Color("ffb99b") if host.advanced_orders else Color("bbaa82"))
 var alert_font=alarm.get_theme_font_size("font_size")
 alarm.size=Vector2(maxf(1,size.x-touch_height*6.*text_scale-64),touch_height) if host.advanced_orders else Vector2(minf(size.x-touch_height*3.1*text_scale-56,ThemeDB.fallback_font.get_string_size(alarm.text,HORIZONTAL_ALIGNMENT_LEFT,-1,alert_font).x+22),ThemeDB.fallback_font.get_height(alert_font)+8)
 fleet.visible=not host.advanced_orders and not host.decoy_armed and not host.knock_armed
 if not host.decoy_armed and not host.knock_armed:
  # WP-36: the TASK line only while its work is actually under way; at rest the status is the current line and the standing hint.
  # WP-128: a result that only says ACCEPTED gives its row to the NEXT line (a REFUSED result keeps its row: it says why).
  var next_line:String=NextStep.step(sim).text
  var accepted:bool=not task_result.is_empty() and bool(task_result.ok)
  for task_text in [WorkTask.line(sim,task) if WorkTask.working(sim,task) else "",WorkTask.result_line(task_result) if not (accepted and not next_line.is_empty()) else "",WorkTask.load_status(sim)]:
   if not task_text.is_empty():intent.text+="\n"+task_text
  # WP-48: why the dive is held when the player did not hold it, and which craft ran out of route.
  var urgent=alarm.visible or (host.lock_warning!=null and host.lock_warning.visible)
  var reason=Words.pause_reason(host)
  # WP-128: the NEXT line says the recovery step itself, so the extraction note (the same fact, older words) is not shown twice.
  var extraction_note:String=preload("res://src/presentation/extraction_hint.gd").line(sim) if not next_line.is_empty() else ""
  for held_line in ([reason] if not reason.is_empty() else [])+route_end.lines(sim,urgent)+StandingNotes.lines(sim,urgent):
   if extraction_note.is_empty() or held_line!=extraction_note:intent.text+="\n"+held_line
  # WP-106: while the dive is stopped the standing line says what RUN will do first (it gives up first like the depth hint,
  # so the strip stays two lines).
  var run_line:String=RouteNotes.run_line(sim) if Words.plate_kind(sim,host)=="run" else ""
  # WP-118: while time runs, a launched craft with no orders is named in the warning colour (oxygen runs, nothing moves).
  # It is a warning row, so it stays (the standing hint gives way to it) rather than being the first line to drop.
  var idle_line:String=RouteNotes.idle_line(sim) if run_line.is_empty() else ""
  strip_idle=idle_line
  # WP-128: the standing line is the NEXT step. It gives way to a lock countdown, to orders about to run, to the no-orders warning and to
  # a situational depth or hearing warning (NextStep.keeps).
  var standing:String=sim.Depth.context(sim)
  if not next_line.is_empty() and not NextStep.keeps(standing):standing=next_line
  if run_line==Words.TEXT.run_none and not next_line.is_empty():run_line=""
  strip_standing=run_line if not run_line.is_empty() else "" if not idle_line.is_empty() else standing
  if not idle_line.is_empty():intent.text+="\n"+idle_line
  if not strip_standing.is_empty():intent.text+="\n"+strip_standing
  if idle_line.is_empty():intent.remove_theme_color_override("font_color")
  else:intent.add_theme_color_override("font_color",Palette.color("warning",UiStyle.WARNING))
 Truthful.apply(self)
 if inner_layout():
  HuntMeter.sync(self)
  host.pause_button.text="RUN" if time_held else "PAUSE"
  host.speed_button.text=host.speed_button.text.replace("\n"," ")
  AirChip.node(self).text=AirChip.lines(sim).replace("\n"," ")
  QuickOrders.fixed_header(self)
 _place_threat_stack()
 host.ocean.threat_bottom=threat_floor();host.ocean.threat_rects_seen=threat_rects()
 StatusView.apply(self)
 _fit_wheel_words()
 segments.sync(self)
 _tidy_strip()
 _one_strip(current_message)
 # WP-128: where the opening tutorial sentence (the tip card teaches the same) pushed the NEXT line off the strip, the sentence gives way.
 if not strip_standing.is_empty() and not intent.text.ends_with("\n"+strip_standing) and strip_standing==NextStep.step(sim).text:
  # The sentences the NEXT line says better (the opening tip, the old go-home sentence) are the ones to give way, the first that makes room.
  var gone:Array=[" · "+current_message] if current_message.begins_with(Words.TEXT.opening_prefix) else []
  gone.append_array(["Record secured. "+Words.TEXT.return_steps+" · ","Record secured. "+Words.TEXT.return_old+" · ","Record secured. "+Words.TEXT.return_steps,"Record secured. "+Words.TEXT.return_old])
  if current_message.begins_with("Record secured."):gone.append(" · "+current_message)  # last resort: the photo's grade is on the camera card
  var strip_font=intent.get_theme_font("font");var strip_size=intent.get_theme_font_size("font_size")
  for piece in gone:
   if not intent.text.contains(piece):continue
   var shorter:String=intent.text.replace(piece,"").strip_edges().trim_suffix("·").strip_edges()+"\n"+strip_standing
   if strip_font.get_multiline_string_size(shorter,HORIZONTAL_ALIGNMENT_LEFT,maxf(1.,host.ocean.chart_width()-32)-8.,strip_size).y<=strip_font.get_height(strip_size)*2.+1.:
    intent.text=shorter;break
 if inner_layout() and not host.advanced_orders:
  intent.visible=true
  var compact_note:String=current_message if (host.decoy_armed or host.knock_armed) else strip_standing if not strip_standing.is_empty() else current_message
  if compact_note.is_empty():compact_note=guard.tap_mode_text()
  intent.text=preload("res://src/presentation/public_copy.gd").short_hud(compact_note.trim_prefix("NEXT: "))
 _fit_intent()
 QuickOrders.sync(self)  # Pat, 10 Dec 2026 ("Yes to all", side by side items 1 and 4): the row sits on the fitted strip
 var aid_font=maxi(14,roundi(touch_height*.26*text_scale))
 # Pat, 10 Dec 2026 ("Yes to all", side by side item 4): the cards below take card_floor(), the strip's top or the quick row's top
 guard.refresh(Vector2(host.ocean.chart_width(),size.y),touch_height,aid_font,card_floor())
 chart_choice.refresh(Vector2(host.ocean.chart_width(),size.y),touch_height,aid_font,card_floor(),not guard.panel.visible and not guard.undo_button.visible)
 contact_card.refresh(Vector2(host.ocean.chart_width(),size.y),touch_height,aid_font,card_floor())
 var hint_size:=size
 var optics_edge:float=host.ocean.optics_left_edge() if inner_layout() else 0.
 if optics_edge>0.:hint_size.x=minf(hint_size.x,optics_edge-4.)
 hints.refresh(hint_size,touch_height,aid_font,left_status_floor() if optics_edge>0. else threat_floor(),_tip_avoid()+[_depth_chip_rects().front() if not _depth_chip_rects().is_empty() else Rect2()],card_floor(),optics_edge>0.)  # WP-115: the tip card keeps off the craft, their labels and the Hunt chip
 # A first-notice tutorial must not cover the very warning it explains.
 if hints.panel.visible and (not Rect2(Vector2.ZERO,size).encloses(hints.panel.get_rect()) or threat_rects().any(func(r):return r.intersects(hints.panel.get_rect())) or (order_dock.visible and hints.panel.get_rect().intersects(order_dock.get_rect()))):hints.panel.hide()
 # A tip card never sits over the order dialog or UNDO, where it would take their taps.
 for aid in [guard.panel,guard.undo_button,contact_card.panel]:
  if hints.panel.visible and aid.visible and hints.panel.get_global_rect().intersects(aid.get_global_rect()):hints.panel.hide()
 if not inner_layout():preload("res://src/presentation/field_tool_view.gd").place_notice(self)
 var blocked=[]
 for button in action_controls().values():
  if button not in fleet.buttons:blocked.append(Rect2(button.global_position-global_position,button.size))
 for label in [intent,alarm]:
  if label.visible:blocked.append(label.get_rect())
 for aid in [guard.panel,guard.undo_button,hints.panel,chart_choice.panel,contact_card.panel]:
  if aid.visible:blocked.append(Rect2(aid.global_position-global_position,aid.size))
 if hints.panel.visible:
  for zone in hints.zones():blocked.append(Rect2(zone.position-global_position,zone.size))  # the tip card's tap area: no craft chip sits in it
 for rect in threat_rects():blocked.append(rect)
 if host.lock_warning!=null and host.lock_warning.visible:blocked.append(host.lock_warning.banner)
 if host.ocean.optical_feed.is_visible_in_tree():blocked.append(host.ocean.optical_feed.get_rect())

 fleet.refresh(blocked)
 # Fleet layout can relocate a radial after the hint was placed. Keep every
 # visible command tappable; retain the pending hint for a later clear view.
 _clear_hint_overlap()
 _note_cards()
 var label_area:=chart_label_bounds()
 label_area.position+=global_position-host.ocean.global_position
 host.ocean.hud_label_bounds=label_area
 host.ocean.ui_blocked_rects=occupied_rects().map(func(r):return Rect2(r.position-host.ocean.global_position,r.size))
 host.ocean.goal_avoid_rects=goal_avoid_rects()  # WP-168
 host.ocean.card_rects=_card_rects()+_depth_chip_rects()  # WP-129: chart labels keep off every floating card and chip
 if host.decoy_armed or host.knock_armed:
  var cancel_floor:float=card_floor() if inner_layout() else intent.position.y if intent.visible else size.y
  close_button.text="CANCEL";close_button.position=Vector2((host.ocean.chart_width()-close_button.size.x)/2,cancel_floor-close_button.size.y-12);close_button.show()
 else:close_button.text="CANCEL" if page=="recovery" else "LOCAL ORDERS" if page=="inspect" and subject.get("subkind","")=="concealed" else "BACK";close_button.visible=host.advanced_orders
 if page=="order_help":instrument_info.text=help_text;host.title_label.hide();host.detail_label.hide()
 queue_redraw()
 if page=="acoustics" or sonar_waterfall.visible:
  if sonar_waterfall.visible:host.title_label.hide();host.detail_label.hide()
  instrument_info.text=preload("res://src/presentation/sonar_history.gd").detail(sim)
  if not transition.is_empty():instrument_info.text="%s → %s · %.1fs remaining\n"%[sim.Depth.NAMES[u.band],sim.Depth.NAMES[transition.to],transition.remaining]+instrument_info.text

 if not inner_layout():HuntMeter.sync(self)
 if has_meta(StatusView.GRID):StatusView.fit_dock(self)

# WP-31: a wheel segment never breaks one word across lines. The type shrinks until the
# longest word fits the segment's text width (floor 10 px); docked rows are left alone.
func _fit_wheel_words():
 if touch_height<=0. or has_meta(StatusView.GRID):return
 var base=maxi(14,roundi(touch_height*.26*text_scale))
 for b in command_controls():
  if b==null or b.get_parent()!=self:continue
  var font=b.get_theme_font("font");var avail=b.size.x-b.get_theme_stylebox("normal").get_minimum_size().x-2.
  var px=base
  while px>10:
   var widest=0.
   for word in b.text.split(" ",false):
    for part in word.split("\n",false):widest=maxf(widest,font.get_string_size(part,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x)
   if widest<=avail:break
   px-=1
  b.add_theme_font_size_override("font_size",px)
# WP-36 (visual review C2): the pause and FLEET controls were drawn flat by the transparent
# boxes layout() gives every HUD button. They keep their rectangles but get a role plate (filled,
# bordered, rounded) from UiStyle: MAIN while paused (the forward action), NORMAL otherwise.
# The plate's content margins stay at the flat look's 2 px, so no rectangle or label fit moves.
const PLATE_KEY="plate_key"
func edge_margin(h:float)->float:
 return maxf(8.,h*12./98.)
func plate(b:Button,role:String):
 var key=role+str(Palette.high_contrast())
 if b.get_meta(PLATE_KEY,"")==key:return
 b.set_meta(PLATE_KEY,key);UiStyle.apply(b,role)
 if b.has_meta(LifeChip.META):b.remove_meta(LifeChip.META)
 for state in ["normal","hover","pressed","focus","disabled"]:
  var box:StyleBox=b.get_theme_stylebox(state).duplicate();box.set_content_margin_all(2);b.add_theme_stylebox_override(state,box)
 b.add_theme_constant_override("outline_size",0 if role==UiStyle.MAIN else 3)
# The pause control's hit area always covers its whole wrapped label, so a tap on the
# visible RESUME line is never lost to the chart below it.
# WP-120: the speed control is one touch height wide, or as wide as the widest word it can show needs (every word
# stays whole: the wrapping is between words). Its text size is the layout's text size.
func _speed_width(px:int)->float:
 var b:Button=host.speed_button
 var font=b.get_theme_font("font");var margin=b.get_theme_stylebox("normal").get_minimum_size().x
 var widest=0.
 for text in [Words.speed_text(1.,false),Words.speed_text(4.,false),Words.speed_text(1.,true)]:
  for word in text.replace("\n"," ").split(" ",false):widest=maxf(widest,font.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x)
 return maxf(touch_height,ceilf(widest+margin+6.))
# The words and plate; the plate is at least the pause plate's height (it grows only if the words need more).
func _sync_speed_button():
 var b:Button=host.speed_button
 var hunted:bool=preload("res://src/time_speed.gd").hunting(host.sim)
 b.text=Words.speed_text(host.time_speed,hunted)
 plate(b,UiStyle.NORMAL if host.time_speed>1.0 else UiStyle.QUIET)
 var px:=maxi(14,roundi(touch_height*.26*text_scale))
 var font=b.get_theme_font("font");var margin=b.get_theme_stylebox("normal").get_minimum_size()
 b.add_theme_font_size_override("font_size",px)
 var need:float=font.get_multiline_string_size(b.text,HORIZONTAL_ALIGNMENT_CENTER,maxf(1.,b.size.x-margin.x),px).y+margin.y
 b.size.y=maxf(ceilf(need),host.pause_button.size.y)
func _fit_pause_button():
 var b:Button=host.pause_button
 var margin=b.get_theme_stylebox("normal").get_minimum_size()
 var text=b.get_theme_font("font").get_multiline_string_size(b.text,HORIZONTAL_ALIGNMENT_CENTER,maxf(1.,b.size.x-margin.x),b.get_theme_font_size("font_size")).y
 if b.size.y<ceilf(text+margin.y):b.size.y=ceilf(text+margin.y)
# WP-129: the floating cards and chips a chart label keeps clear of (the ocean's coordinates): the tip card, the order card and
# UNDO, the target and contact cards and the Hunt chip. The lock card and the threat stack are already in threat_rects.
# WP-168: what the GOAL bearing chip keeps off: every header plate (pause, SPEED, AIR, MENU's reserved slot, FLEET), the Hunt chip and the CHART chip.
func goal_avoid_rects()->Array:
 var result:Array=[]
 if host.screen!="mission":return result
 for control in [host.pause_button,host.speed_button,host.advanced_button,get_meta(HuntMeter.CHIP) if has_meta(HuntMeter.CHIP) else null,AirChip.node(self)]:
  if is_instance_valid(control) and control.is_visible_in_tree():result.append(Rect2(control.global_position-global_position,control.size))
 var slot:=MenuChip.slot(self)
 if slot.has_area():result.append(slot)
 if inner_layout() and intent.visible:result.append(intent.get_rect())
 var row:=QuickOrders.rect(self)  # Pat, 10 Dec 2026 ("Yes to all", side by side item 4)
 if row.has_area():result.append(row)
 result.append_array(_depth_chip_rects())
 result.append_array(HuntMeter.note_rects(self))
 if guard.mode_visible():result.append(guard.mode_rect())
 return result
# WP-167: the CHART: <depth> chip is itself a thing chart labels keep off (it sat over OWN SHUTTER). Not in _card_rects, which the chip avoids.
func _depth_chip_rects()->Array:
 if host.screen!="mission" or not host.sim.outcome.is_empty() or (host.advanced_orders and not inner_layout()):return []
 return [guard.chart_label_rect()]
func _card_rects()->Array:
 var result:Array=[]
 var chip=get_meta(HuntMeter.CHIP) if has_meta(HuntMeter.CHIP) else null
 for aid in [guard.panel,guard.undo_button,hints.panel,chart_choice.panel,contact_card.panel,chip]:
  if is_instance_valid(aid) and aid.is_visible_in_tree():result.append(Rect2(aid.global_position-host.ocean.global_position,aid.size))
 var row=QuickOrders.node(self)  # Pat, 10 Dec 2026 ("Yes to all", side by side item 4): chart labels keep off the quick row
 if row!=null and row.is_visible_in_tree():result.append(Rect2(row.global_position-host.ocean.global_position,row.size))
 result.append_array(HuntMeter.note_rects(self))
 if guard.mode_visible():result.append(guard.mode_rect())
 return result
# WP-115: what a tip card must not cover: every craft, every craft's label, and the Hunt chip (rects in this control's coordinates).
func _tip_avoid()->Array:
 var result:Array=HuntMeter._craft_touch_rects(self)
 result.append_array(threat_rects())  # a lock card, contact lines and the threat stack are read before any tip
 result.append_array(HuntMeter.note_rects(self))
 for reading in fleet.readouts:result.append(Rect2(fleet.position+reading.rect.position,reading.rect.size))
 var chip=get_meta(HuntMeter.CHIP) if has_meta(HuntMeter.CHIP) else null
 if is_instance_valid(chip) and chip.visible:result.append(Rect2(chip.global_position-global_position,chip.size))
 # WP-145: the viewfinder panel takes touches first (its footer scrolls), so a tip card over it lost its GOT IT taps
 var feed=host.ocean.optical_feed
 if feed!=null and feed.visible:result.append(Rect2(feed.global_position-global_position,feed.size))
 var row:=QuickOrders.rect(self)  # Pat, 10 Dec 2026 ("Yes to all", side by side item 4): a tip card keeps off the quick row
 if row.has_area():result.append(row)
 return result
# WP-115: one rule for "a card or prompt just closed": the chart ignores taps for UiStyle.TAP_AFTER_CLOSE_MS afterwards.
# A card or prompt is one of the panels below, or the lock card; the time is noted when one that was up is gone.
var cards_were_up=false
var cards_closed_ms:=-1000000
func _cards_up()->bool:
 if hints.panel.visible or guard.panel.visible or chart_choice.panel.visible or contact_card.panel.visible:return true
 return host.lock_warning!=null and host.lock_warning.visible
func _note_cards()->void:
 var up:bool=_cards_up()
 if cards_were_up and not up:cards_closed_ms=UiStyle.now_ms()
 cards_were_up=up
func tap_just_after_close()->bool:
 return UiStyle.now_ms()-cards_closed_ms<UiStyle.TAP_AFTER_CLOSE_MS
func _clear_hint_overlap():
 if hints.panel.visible and (command_controls()+[close_button,sheet]).any(func(b):return b.is_visible_in_tree() and hints.overlaps(b.get_global_rect())):hints.panel.hide()  # the card's tap area never covers a command

func _draw():
 caption_rects.clear()
 if host==null or not host.advanced_orders or inner_layout():return
 var h=touch_height;var font=ThemeDB.fallback_font;var text_size=maxi(CenterLayout.STYLE.floor_px,roundi(h*.26*text_scale))
 var tether=anchor.clamp(Vector2.ONE*12,size-Vector2.ONE*12)
 draw_line(tether,center,Color(.3,.8,.8,.32),1.5)
 draw_circle(tether,5,Color("80cbc8"),false,1.5)
 if page in ["inspect","signals","recovery","order_help"]:return
 if has_meta(StatusView.GRID):return
 StatusView.draw_disc(self,ring_radius-h*.7,Color(.012,.038,.055,.78))
 for i in ring_buttons.size():
  var points=PackedVector2Array();var from=-PI/2+TAU*(i-.5)/ring_buttons.size()+.012;var until=-PI/2+TAU*(i+.5)/ring_buttons.size()-.012
  for j in 13:points.append(center+StatusView.radial_point(self,lerpf(from,until,j/12.),ring_radius-h*.65))
  for j in 13:points.append(center+StatusView.radial_point(self,lerpf(until,from,j/12.),ring_radius+h*.6))
  var fill=Color(.025,.095,.12,.9) if not ring_buttons[i].disabled else Color(.025,.04,.05,.9)
  if segments.is_armed(ring_buttons[i]):fill=UiStyle.role_colors(UiStyle.MAIN).fill
  draw_colored_polygon(points,fill)
 StatusView.draw_outline(self,ring_radius-h*.65,Color(.3,.72,.74,.45),1.5)
 StatusView.draw_outline(self,ring_radius+h*.6,Color(.3,.72,.74,.6),1.5)
 for i in ring_buttons.size():
  var a=-PI/2+TAU*(i-.5)/ring_buttons.size();var inner=StatusView.radial_point(self,a,ring_radius-h*.65);var outer=StatusView.radial_point(self,a,ring_radius+h*.6)
  draw_line(center+inner,center+outer,Color(.3,.72,.74,.4),1)
 var title=subject.get("name","SITE") if subject.get("kind","") in ["objective","salvage","plant","habitat"] else host.sim.units[host.sim.selected].name
 var command_sites=host.ocean.observable_sites() if page=="craft" else []
 var caption=("MORE TOOLS" if page=="field_tools" else page.to_upper().replace("_"," ")) if page!="craft" else ("COMMAND · SITES %d"%command_sites.size() if Expedition.active(host.sim) else "COMMAND · %d/%d"%[command_sites.filter(func(o):return o.captured).size(),command_sites.size()])
 if page=="acoustics":
  var body=host.sim.units[host.sim.selected];caption=host.sim.Depth.NAMES[body.band]
  if not body.transition.is_empty():caption+=" → "+host.sim.Depth.NAMES[body.transition.to]+" %.1fs"%body.transition.remaining
 if page=="plant":caption=WarningChain.power_label(host.sim,WarningChain.context(host.sim))+" · LOCAL 60m"
 if page=="delivery":caption="LOCAL LINK · 60m · SETTLED"
 if page=="salvage":
  var context=host.sim.salvage_context(subject.item)
  caption=host.sim.units[host.sim.selected].name+" · %dm / 60m"%roundi(context.distance)
 if subject.get("subkind","")=="berth_control":caption="AUDIBLE 950m / 6s"
 elif subject.get("subkind","")=="wake_repeater":caption="ONE PLAYBACK · LOCAL65m" if not Wake.context(host.sim).used else "LAST PLAYBACK SPENT"
 elif subject.get("subkind","")=="rendezvous_hull":
  var hull=Rendezvous.projection(host.sim).hull
  if not hull.is_empty():caption=str(hull.phase).to_upper()+" · LOCAL FIX" if hull.live else "STALE · %ds AGO"%floori(hull.age)
 var lines=[title,caption] if page!="choose" else []  # WP-153: the chooser asks which craft; its heading does not name one
 var optional:Array=[]  # lowest priority first: dropped, not shrunk, when the lines do not fit at the reading floor
 if page=="acoustics":
  var carry=acoustics_carry_caption()
  if not carry.is_empty():lines.append(carry);optional.append(carry)
 if page=="cache":lines.append_array(Cache.captions(host.sim))
 # WP-52: an armed two-tap segment, or the segment under the finger, puts its cost in the centre; a greyed segment's reason follows a tap on it.
 var focus_key:String=segments.armed
 if focus_key.is_empty() and wheel_focus!=null and ring_buttons.has(wheel_focus):focus_key=SegmentState.key_of(wheel_focus)
 var cost:Array=[]
 if not focus_key.is_empty():cost=Words.cost_lines(focus_key,host.sim)
 if page=="plant":lines.append(WarningChain.radial_state(WarningChain.context(host.sim)))
 elif not cost.is_empty():
  lines.append_array(cost)
  if segments.armed!="":lines.append(Words.TEXT.confirm)
 elif page=="craft" and host.order_buttons.camera in ring_buttons:lines.append_array(camera_caption())
 var refusal=get_meta(SegmentState.FEEDBACK_META,{})
 if refusal.get("reason","")==host.sim.message and refusal.get("page","")==page and refusal.get("unit",-1)==host.sim.selected and not refusal.get("reason","").is_empty():lines.append(refusal.reason)
 # WP-108: a greyed segment under the finger (and a greyed PING SONAR on its own page) shows why in the centre at once, not after a tap.
 var grey:Button=wheel_focus if wheel_focus!=null and ring_buttons.has(wheel_focus) else (extra.sonar_emit if page=="acoustics" and ring_buttons.has(extra.sonar_emit) else null)
 if grey!=null and grey.disabled:
  var why=str(grey.get_meta("truthful_reason",""))
  if not why.is_empty() and not lines.has(why):lines.append(why)
 if page=="acoustics":lines.append(Words.TEXT.ping_caption);optional.push_front(Words.TEXT.ping_caption)
 if page in ["object","salvage","plant","habitat"]:
  var work=WorkTask.captions(host.sim,subject);lines.append_array(work);optional.append_array(work)
 if page=="choose":lines.append(Words.choose_prompt(target_choices))
 if page!="choose":optional.append(caption)  # the page's own heading goes last of all
 lines=StatusView.captions(self,lines)
 # WP-36: each line wraps to the disc's chord at its own height, then the type shrinks until every line lies inside the disc.
 var radii=(ring_radius-h*.7)*(get_meta(StatusView.AXES)/ring_radius if has_meta(StatusView.AXES) else Vector2.ONE)
 var disc_top=center.y-radii.y+4.
 var fitted=CenterLayout.fit_disc(lines,font,text_size,center,radii,close_button.position.y-maxf(CenterLayout.STYLE.min_gap,h*text_scale*CenterLayout.STYLE.caption_gap)-disc_top,func(count,size_):return CenterLayout.first_baseline(center.y,close_button.get_rect(),h,text_scale,count,font,size_),CenterLayout.reading_floor(self),optional)
 lines=fitted["lines"];text_size=fitted["size"];caption_size=text_size
 caption_texts=lines.duplicate()
 var first_y=fitted["first_y"]
 for n in lines.size():
  var text=lines[n];var width=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,text_size).x
  var baseline=Vector2(center.x-width/2,first_y+n*(text_size+CenterLayout.STYLE.line_gap))
  caption_rects.append(Rect2(baseline-Vector2(0,font.get_ascent(text_size)),Vector2(width,font.get_height(text_size))))
  draw_string(font,baseline,text,HORIZONTAL_ALIGNMENT_LEFT,-1,text_size,Color("a8d9d5"))
func acoustics_carry_caption()->String:
 var sim=host.sim
 return sim.Depth.SurvivorAscent.line(sim.mission,sim.selected,sim.units[sim.selected],true)
# What the contextual action will aim at and whether it is ready, shown before the tap. The segment already
# names the action, so the lines are the target, then one state line (READY or the one reason, reach once).
func camera_caption() -> Array:
 var sim=host.sim
 var held=WorkTask.held_reason(sim,task)
 if not held.is_empty():return ["TASK "+WorkTask.label(sim,WorkTask.site(sim,task)),"HELD · OPEN THE OTHER JOB"]
 var context=sim.camera_context();var target=int(context.get("target",-1))
 if target==-2:return ["SIREN "+preload("res://src/simulation/siren_tag.gd").tag(int(context.get("siren",0)))]
 if target>=0 and target<sim.mission.objectives.size():
  var site=sim.mission.objectives[target]
  var Range=preload("res://src/presentation/photo_shutter/range_caption.gd")
  var lines=[Words.ORDER_NOTES.target%sim.Photo.label(site).to_upper()]  # WP-156: the first line says it is the target
  lines.append_array(Range.line(sim,site,context.get("ready",false)).split("\n"))  # a search-area line breaks before its reach
  var why:String=Range.why(context,site)
  if not why.is_empty():lines.append(why)
  return lines
 return ["NO SITE IN RANGE"]
func action_controls() -> Dictionary:
 var result={}
 for c in find_children("*","Button",true,false)+host.zoom_buttons:
  if c.is_visible_in_tree() and c.has_meta("action"):result[c.get_meta("action")]=c
 if host.zoom_buttons[2].is_visible_in_tree():result["fit"]=host.zoom_buttons[2]
 return result
func blocks(point:Vector2) -> bool:
 if host.advanced_orders:return true
 if guard!=null and (guard.blocks(point) or hints.blocks(point) or chart_choice.blocks(point) or (contact_card!=null and contact_card.blocks(point))):return true
 if host.lock_warning!=null and host.lock_warning.blocks(point):return true  # the lock card's move buttons own their taps
 for b in action_controls().values():
  if b.get_global_rect().has_point(point):return true
 return host.ocean.optical_feed!=null and host.ocean.optical_feed.blocks_point(point)
func occupied_rects() -> Array:
 var result=[]
 for c in action_controls().values():result.append(c.get_global_rect())
 # Visual placement avoids the whole plate; blocks() owns only real controls.
 if fleet!=null and fleet.is_visible_in_tree():
  for reading in fleet.readouts:result.append(Rect2(fleet.global_position+reading.rect.position,reading.rect.size))
  for reading in fleet.readouts:
   if reading.tag_rect.has_area():result.append(Rect2(fleet.global_position+reading.tag_rect.position,reading.tag_rect.size))  # WP-129: the craft's name chip
 if intent.visible:result.append(intent.get_global_rect())
 if alarm.visible:result.append(alarm.get_global_rect())
 # WP-115: chart labels (the off-screen bearing labels among them) also keep off the mode banner and the RIDER chip
 # (host.status_label). (Cards and the short-lived Hunt notes are not counted: the playfield keeps its water.)
 var banner=host.get("status_label")
 if banner is Control and banner.is_visible_in_tree():result.append(banner.get_global_rect())
 for rect in threat_rects():result.append(Rect2(global_position+rect.position,rect.size))
 if host.advanced_orders:result.append(Rect2(center-Vector2.ONE*(ring_radius+touch_height*.65),Vector2.ONE*(ring_radius+touch_height*.65)*2))
 return result
