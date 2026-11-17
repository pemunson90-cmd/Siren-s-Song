extends SceneTree
# WP-176: Glass Reach and Iron Choir (operations 14-29) name the next unmet step of their work on the NEXT line, in the shut recovery
# mouth's reason, and (where a marker is on the chart) as the GOAL point; the work was only in the briefing before.
const Sim=preload("res://src/simulation/simulation.gd")
const NextStep=preload("res://src/presentation/next_step.gd")
const W=preload("res://src/presentation/hud_words.gd")
const PlayerDive=preload("res://tests/fixtures/player_dive.gd")
const Manifest=preload("res://src/presentation/recovery_manifest.gd")
const GoalBearing=preload("res://src/presentation/goal_bearing/goal_bearing.gd")
const BriefingRows=preload("res://src/campaign/onboarding2/briefing_rows.gd")
const Expedition=preload("res://src/presentation/expedition_operations.gd")
class Chart:
 var sim
 var presenting_mission=true
 var size=Vector2(900,600)
 var ui_blocked_rects=[]
 var goal_avoid_rects=[]
 func observable_sites()->Array:return sim.observable_sites()
 func screen_position(world:Vector2)->Vector2:return world+Vector2(1500,0)
class Manual:
 var expedition={}
 var lines:Array=[]
 func _menu_text(line:String,_font:int)->void:lines.append(line)
var checks=0
var failures=0
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures+=1;printerr("FAIL: ",label)
# Every required record filed, as the testers' state: "objectives" all captured, only the work remains.
func filed(id:int)->Object:
 var s=Sim.new();s.start(id)
 for o in s.mission.objectives:o.captured=true
 return s
func show(s,tag:String)->Dictionary:
 var step:Dictionary=NextStep.step(s)
 var why:String=s.corridor_blocked_reason(s.extraction_corridors()[0])
 print(tag," | NEXT: ",step.text," | site: ",step.site.get("pos","none")," | mouth: ",why)
 return step
func rescue_guidance()->void:
 var chart=Chart.new();chart.sim=Sim.new();chart.sim.start(41)
 var s=chart.sim
 var bearing=GoalBearing.new();bearing.ocean=chart
 var step=NextStep.step(s)
 bearing._process(0.0)
 check(step.text.contains("locate the occupied pod") and step.site.is_empty() and bearing.info.is_empty(),
  "41: before locating the pod, NEXT and GOAL disclose neither pod nor closed recovery position")
 s.mission.signal_sources[0].located=true
 var pod=s.witness_status().capsule
 step=NextStep.step(s);bearing._process(0.0)
 check(step.text.contains("WINCH") and step.site.get("pos")==pod.pos and bearing.info.get("target")==pod.pos,
  "41: the known occupied pod is a winch target")
 s.units[0].band=s.Depth.cargo_band(s,pod.id);s.units[0].pos=pod.pos
 s.Witness.collect_at(s,0,pod.pos)
 step=NextStep.step(s);bearing._process(0.0)
 var harbour=s.witness_status().harbour
 check(s.mission.objectives[0].captured and step.text.contains("LAND WITNESS at SOUTH BOAT LIFT")
  and bearing.info.get("target")==harbour.pos,"41: filing the boarding record switches guidance to the actual lift")
 check(s.required_work_step().text==W.TEXT.work_land_witness%harbour.name,"41: boarding does not satisfy required witness work")
 s.units[0].band=1;s.units[0].pos=harbour.pos+Vector2(10,0);s.units[0].vel=Vector2.ZERO
 check(s.command("witness_land"),"41: physical LAND at the lift remains available")
 s.units[0].pos=harbour.pos+Vector2(100,0)
 step=NextStep.step(s)
 check(s.all_records() and step.text.contains("bring Quietus") and step.site.get("pos")==harbour.pos,
  "41: LAND unlocks Quietus recovery guidance")
 chart.sim=Sim.new();chart.sim.start(9)
 bearing._process(0.0)
 check(bearing.info.is_empty(),"9: unlocated required receiver does not retain a previous GOAL or point to a closed mouth")
 bearing.free()
func material_departure(id:int,key:String)->void:
 var s=filed(id)
 check(PlayerDive.launch_drones(s).is_empty(),"%d: deploy the drone that carries the material"%id)
 var artifact=s.mission[key].artifact
 artifact.state="cargo";artifact.carrier=1
 var corridor=s.extraction_corridors()[0]
 s.units[0].pos=corridor.pos;s.units[0].vel=Vector2.ZERO;s.units[0].band=1
 s.units[1].band=2;s.units[1].pos=corridor.pos;s.units[1].vel=Vector2.ZERO
 var dep=s.departure_context()
 check(not dep.available and dep.get("reason")=="carrier" and Manifest.away_reason(s)==str(dep.text).to_upper(),
  "%d: the manifest reports why a cargo carrier in the wrong band blocks departure"%id)
 var step=NextStep.step(s)
 check(step.text.contains("material carrier") and step.site.get("pos")==corridor.pos,
  "%d: NEXT names the same material-carrier blocker and mouth"%id)
 check(not s._try_extract(corridor,true) and s.message==dep.text and s.outcome.is_empty(),
  "%d: even explicit confirmation cannot extract without the material carrier"%id)
 s.units[1].band=1
 check(s.departure_context().available and Manifest.away_reason(s).is_empty() and s._try_extract(corridor,true) and s.outcome=="won",
  "%d: a settled material carrier in the same mouth makes recovery possible"%id)
func authored_guidance()->void:
 var s=Sim.new();s.start(34)
 check(NextStep.step(s).text.contains("search the dashed area for FEED SLUICE"),"34: unidentified machinery is still a search task")
 s.SiteSearch.reveal_all(s)
 var step=NextStep.step(s)
 check(step.text.contains("WORK at FEED SLUICE") and not step.text.contains("photograph"),
  "34: NEXT labels the mandatory machine with its WORK action")
 check(BriefingRows.goal(37,"").contains("WINCH its screw in DEEP"),"37: compact briefing names the mandatory screw winch")
 for id in [22,30,32,37,41]:
  var manual=Manual.new()
  var expected={22:"CHOIR WORK",30:"Photograph",32:"REACH WORK",37:"REACH WORK",41:"RESCUE ORDERS"}[id]
  check(Expedition.briefing(manual,id) and manual.lines[0].contains(expected),
   "%d: supplementary orders name the operation's actual work system"%id)
func _init():
 var s=filed(15)
 var step=show(s,"15 Needle Strait, records filed")
 check(step.text==W.TEXT.next_work%W.TEXT.work_vane,"15: NEXT names the RELEASE VANE")
 check(step.site.get("pos",Vector2.ZERO)==s.mission.glass_reach.work_pos,"15: GOAL is the vane marker already on the chart")
 check(s.corridor_blocked_reason(s.extraction_corridors()[0]).contains("RELEASE VANE"),"15: the shut mouth names the vane")
 s.mission.glass_reach.choice="vane"
 check(s.required_work_step().is_empty() and s.all_records(),"15: once the vane is released nothing is left to name and the mouth opens")
 s=filed(18)
 step=show(s,"18 anchorage")
 check(step.text.contains("SERVICE or SEVER"),"18: NEXT names the anchorage choice")
 s=filed(17)
 step=show(s,"17 archive spindle")
 check(step.text.begins_with("NEXT: WINCH") or step.text.contains("WINCH"),"17: NEXT names the winch of the material")
 s=filed(22)
 step=show(s,"22 Hammerwake, start")
 check(step.text.contains("open LOCK A"),"22: first the lane gate LOCK A")
 check(s.corridor_blocked_reason(s.extraction_corridors()[0]).contains("LOCK A"),"22: the shut mouth names LOCK A")
 s.mission.iron_choir.sites[1].done=true
 step=show(s,"22 after LOCK A")
 check(step.text.contains("START WEST VOYAGE") and step.text.contains("RELEASE"),"22: then START WEST VOYAGE at RELEASE")
 s.mission.iron_choir.load.state="transit";s.mission.iron_choir.route_choice="west"
 step=show(s,"22 sled in transit")
 check(step.text.contains("wait for the FREIGHT SLED to arrive"),"22: the sled running free: wait for it")
 s.mission.iron_choir.arrived=true
 step=show(s,"22 sled at dock, not yet seen")
 check(step.text.contains("watch the FREIGHT SLED arrive"),"22: arrived but unconfirmed: watch it")
 s.mission.iron_choir.receipt=true
 check(s.required_work_step().is_empty(),"22: receipt in, nothing left")
 s=filed(23)
 step=show(s,"23 locks")
 check(step.text.contains("open LOCK A"),"23: LOCK A first")
 s.mission.iron_choir.sites[0].done=true
 check(s.required_work_step().text.contains("open LOCK B"),"23: then LOCK B")
 s.mission.iron_choir.sites[1].done=true
 check(s.required_work_step().text.contains("open LOCK C"),"23: then LOCK C")
 s.mission.iron_choir.sites[2].done=true
 check(s.required_work_step().is_empty(),"23: all three open, nothing left")
 s=filed(24)
 step=show(s,"24 ballast")
 check(step.text.contains("ATTACH the BALLAST") and step.text.contains("BYPASS or ISOLATE"),"24: attach and tow the ballast to BYPASS or ISOLATE")
 s.mission.iron_choir.load.state="towed";s.mission.iron_choir.load.carrier=0
 check(s.required_work_step().text.contains("tow the BALLAST to BYPASS or ISOLATE"),"24: towing: take it to BYPASS or ISOLATE")
 s=filed(26)
 step=show(s,"26 spindle")
 check(step.text.contains("WINCH"),"26: winch the spindle")
 s=filed(27)
 step=show(s,"27 counterweight")
 check(step.text.contains("LOCK A"),"27: LOCK A first")
 s=filed(28)
 step=show(s,"28 bell")
 check(step.text.contains("LOCK A"),"28: LOCK A first")
 s=filed(29)
 step=show(s,"29 split")
 check(step.text.contains("LOCK C") and step.text.contains("DISMANTLE"),"29: LOCK C then RECONNECT, or DISMANTLE")
 s.mission.iron_choir.sites[0].done=true
 check(s.required_work_step().text.contains("RECONNECT now"),"29: breaker thrown: RECONNECT now")
 s.mission.iron_choir.choice="reconnect"
 check(s.required_work_step().is_empty(),"29: choice made, nothing left")
 # A hidden material position is not given away: the unseen winch step carries no chart point.
 s=filed(26);s.units[0].pos=Vector2(80,80)
 step=NextStep.step(s)
 if not s.visible(s.mission.iron_choir.artifact.pos,s.mission.iron_choir.artifact.band):check(not step.site.has("pos"),"26: unseen spindle: no chart point named")
 # WP-178: id 12 The Concealed Record: the witness is landed and the records are in; the tow work is what is left.
 s=filed(12)
 s.mission.witness_evacuation.state="landed"
 for src in s.mission.signal_sources:src.located=true
 s.mission.concealed_harbour.known=true;s.mission.concealed_harbour.phase="ready"
 step=show(s,"12 witness landed, float untouched")
 check(s.mission.concealed_harbour.thread=="deep","12: test runs the deep thread")
 check(step.text.contains("ATTACH TOW") and step.text.contains("90 m"),"12: NEXT names the tow and the 90 m haul")
 check(step.site.get("pos",Vector2.ZERO)==Vector2(1840,1040),"12: GOAL is the float")
 check(s.corridor_blocked_reason(s.extraction_corridors()[0]).contains("ATTACH TOW"),"12: the shut mouth names the tow, not the records")
 s.mission.concealed_harbour.phase="towing";s.mission.concealed_harbour.carrier=0
 check(s.required_work_step().text.contains("HAUL the float"),"12: towing: haul it 90 m")
 s.mission.concealed_harbour.connected=false
 check(s.required_work_step().text.contains("RELEASE the tow"),"12: trace out, still towing: release it")
 s.mission.concealed_harbour.phase="ready";s.mission.concealed_harbour.carrier=-1
 step=show(s,"12 released, reply pending")
 check(step.text.contains("station reply") and step.site.get("pos",Vector2.ZERO)==Vector2(2180,800),"12: then the station reply, marked at its point")
 s.mission.concealed_harbour.receipt=true;s.mission.structures.erase(s.Concealed.TRACE_BLOCK)
 check(s.required_work_step().is_empty(),"12: receipt in and trace gone: nothing left")
 s=filed(12)
 check(s.required_work_step().is_empty(),"12: witness not landed yet: the witness step is not this one's to name")
 # WP-178: id 10 Warning Chain: plant orders, not a camera hold.
 s=Sim.new();s.start(10)
 step=show(s,"10 start")
 check(step.text.contains("START BACKUP at the WEST SERVICE INLET") and not step.text.contains("photograph"),"10: NEXT names START BACKUP, no photograph")
 s.mission.warning_chain.power="backup";s.mission.objectives[0].captured=true
 step=show(s,"10 backup running")
 check(step.text.contains("EAST ROUTING PANEL") and step.text.contains("SERVICE or NORTH MAST") and not step.text.contains("within 240"),"10: then choose the output at the EAST ROUTING PANEL")
 s.mission.warning_chain.output="mast";s.mission.objectives[1].captured=true
 step=show(s,"10 output chosen")
 check(step.text.contains("SEND WARNING") and step.site.get("pos",Vector2.ZERO)==s.Chain.layout(s.mission).panel,"10: then SEND WARNING at the panel")
 s.mission.warning_chain.sends=["service"]
 check(s.required_work_step().text.contains("NORTH MAST"),"10: service sent without a receipt: the NORTH MAST")
 s.mission.warning_chain.result={"output":"mast","proof":"mast_transmission","time":1.0,"origin":Vector2.ZERO};s.mission.objectives[2].captured=true
 check(s.required_work_step().is_empty(),"10: commissioned: nothing left")
 # WP-178: id 13 The Open Warning: after the transmission, the acknowledgement, the launch crossing, its arrival.
 s=Sim.new();s.start(13)
 s.mission.objectives[0].captured=true;s.mission.signal_sources[0].active=true
 step=show(s,"13 transmitted")
 check(step.text.contains("LOCAL WARNING ACKNOWLEDGEMENT") and not step.text.contains("PICKUP"),"13: transmitted: the acknowledgement is named, not the pickup")
 for o in s.mission.objectives:
  if o.site_id=="warning_reply":o.captured=true
 s.mission.objectives.append({"site_id":"warning_reply","name":"LOCAL WARNING ACKNOWLEDGEMENT","pos":Vector2(1840,440),"captured":true})
 step=show(s,"13 acknowledged, no course")
 check(step.text.contains("EXPOSED or SHELTERED") and not step.text.contains("search"),"13: acknowledged: launch the recipient (EXPOSED or SHELTERED)")
 # WP-182: the recipient's wheel takes the job slot only when no job is in reach; at the pickup the slot stays the listen.
 var RecipientView=load("res://src/presentation/warning_recipient_view.gd")
 s.mission.warning_recipient.seen={"pos":Vector2(1840,500),"angle":0.0,"hull":100.0,"alive":true,"phase":"moored","time":0.0}
 check(not RecipientView.primary_subject(s).is_empty() and RecipientView.primary_subject(s).subkind=="warning_recipient","13: acknowledged, no job in reach: the recipient's controls own the slot")
 var pickup=s.mission.objectives.filter(func(o):return o.site_id!="warning_reply" and o.site_id!="warning_transmission")
 if pickup.is_empty():check(false,"13: a pickup objective exists")
 else:
  s.units[0].pos=pickup[0].pos;s.units[0].vel=Vector2.ZERO;s.units[0].band=1
  var held=s.camera_context()
  check(held.get("ready",false) and RecipientView.primary_subject(s).is_empty(),"13: at the pickup with the listen ready: the recipient does not take the job slot")
 s.mission.warning_recipient.course="exposed"
 step=show(s,"13 launch under way")
 check(step.text.contains("watch the WARNING RECIPIENT arrive"),"13: under way: watch it arrive")
 s.mission.warning_recipient.receipt=true
 check(s.Recipient.next_step(s).is_empty(),"13: arrival received: nothing left of the crossing")
 # WP-180: id 8 Shelf Return: two watch replies, not a photograph.
 s=Sim.new();s.start(8)
 step=show(s,"8 start, nothing located")
 check(step.text.contains("find the UPPER BUNKER SECTION") and step.text.contains("common alarm") and not step.text.contains("photograph") and not step.site.has("pos"),"8: nothing located: find a section or sound the alarm, no chart point given")
 s.mission.shelf_habitat.seen["east"]={"time":0.0,"closing":0.0,"live":true}
 step=show(s,"8 lower section seen")
 check(step.text.contains("LOCAL WARNING") and step.text.contains("LOWER BUNKER SECTION") and step.site.get("pos",Vector2.ZERO)==Vector2(1700,1200),"8: seen section: warn it locally, GOAL is the section")
 s.mission.shelf_habitat.warned_at["east"]=0.0;s.mission.shelf_habitat.methods["east"]="local"
 step=show(s,"8 lower warned, reply pending")
 check(step.text.contains("receive the LOWER BUNKER SECTION reply") and step.text.contains("850 m"),"8: warned: bring a craft to hear its reply")
 s.mission.shelf_habitat.receipts=["east"]
 step=show(s,"8 lower reply in, upper unseen")
 check(step.text.contains("find the UPPER BUNKER SECTION") and not step.site.has("pos"),"8: lower reply in: the unseen upper section is found first, no position given")
 s.mission.shelf_habitat.alarm_used=true
 check(s.Shelf.next_step(s).text.contains("alarm is spent"),"8: alarm spent: only the local warning is named")
 s.mission.shelf_habitat.warned_at["west"]=0.0;s.mission.shelf_habitat.methods["west"]="common"
 step=show(s,"8 upper warned by the alarm, never located")
 check(step.text.contains("receive the UPPER BUNKER SECTION reply") and step.text.contains("not found") and not step.site.has("pos"),"8: warned by the alarm but not located: bring a craft within earshot, no position")
 s.mission.shelf_habitat.seen["west"]={"time":0.0,"closing":0.0,"live":true}
 step=show(s,"8 upper located")
 check(step.site.get("pos",Vector2.ZERO)==Vector2(560,1000),"8: once located the chart point is the section")
 s.mission.shelf_habitat.receipts=["east","west"]
 check(s.Shelf.next_step(s).is_empty(),"8: both replies aboard: nothing left")
 # Operations without Reach or Choir work are untouched.
 s=Sim.new();s.start(1)
 check(s.required_work_step().is_empty(),"1: no Reach or Choir work to name")
 authored_guidance()
 rescue_guidance()
 material_departure(17,"glass_reach")
 material_departure(26,"iron_choir")
 print("REQUIRED WORK CHECKS ",checks," FAILURES ",failures);quit(1 if failures else 0)
