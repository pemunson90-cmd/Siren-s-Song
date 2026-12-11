extends SceneTree
# WP-123 (Pat, 14 Nov: "a direct controller for the workers or critics ... they should be able to drive headlessly").
# The proof: Campaign operation 01 played to a recovered result through the play API only (state, order, run), with no
# pixel tap and no debug command, plus the guards that make the API honest: state never names an unreceived Siren,
# `truth` is debug-only and marked, an order does only what a player can, a refusal carries the game's own words.
const Api=preload("res://src/play_api/play_api.gd")
const Confluence=preload("res://src/presentation/confluence_resolution.gd")
const Concealed=preload("res://src/simulation/concealed_harbour.gd")
var checks=0
var failures=0
func check(ok,label):
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",label)
func _initialize():call_deferred("run")
func settle():
	for n in 4:await process_frame
func make():
	var game=load("res://scenes/main.tscn").instantiate()
	game.store.path="user://wp123-%d.save"%Time.get_ticks_usec()
	root.add_child(game);await settle()
	return game

func recall_results():
	var game=await make()
	var started=await Api.order(game,{"order":"start","operation":1})
	var deployed=await Api.order(game,{"order":"deploy","craft":"DRONE A"})
	check(started.ok and deployed.ok,"recall result fixture starts paused with a deployed drone")
	var sim=game.sim
	var drone:Dictionary=sim.units[1]
	var request:={"order":"recall","craft":"DRONE A"}
	var first=await Api.order(game,request)
	var goals:Array=sim.route_goals(1)
	check(first.ok and not goals.is_empty(),"an ordinary recall reports acceptance and sets the course")
	var again=await Api.order(game,request)
	check(again.ok and sim.route_goals(1)==goals,"recall can accept the same course twice")
	# Fixture: keep the old accepted recall route while the drone is at a different depth.
	drone.band=(int(sim.units[0].band)+1)%3
	var refused=await Api.order(game,request)
	check(not refused.ok and str(refused.get("refusal","")).begins_with("Needs ")
		and sim.route_goals(1)==goals,"a refused recall leaves the old course and carries the game's depth explanation")
	var all_request:={"order":"recall","craft":"QUIETUS"}
	var refused_all=await Api.order(game,all_request)
	check(not refused_all.ok and str(refused_all.get("refusal","")).contains("Needs ")
		and sim.route_goals(1)==goals,"recall all refuses when only an old route remains")
	drone.band=sim.units[0].band
	var accepted_all=await Api.order(game,all_request)
	check(accepted_all.ok and sim.route_goals(1)==goals,"recall all reports acceptance when a deployed drone takes the same course")
	# Fixture: the first drone is lost and selection is now on the other drone.
	drone.alive=false
	var deployed_other=await Api.order(game,{"order":"deploy","craft":"DRONE B"})
	var other:Dictionary=sim.units[2]
	var other_route:Array=other.route.duplicate(true)
	var other_recall:bool=other.get("recall",false)
	var lost_request=await Api.order(game,request)
	check(deployed_other.ok and sim.selected==2 and not lost_request.ok
		and other.route==other_route and other.get("recall",false)==other_recall,
		"requesting recall for lost Drone A does not recall selected Drone B")
	game.queue_free()
	await settle()

func campaign_work_controls():
	root.size=Vector2i(2208,1080)
	await settle()
	var game=await make()
	game.completed=[0,1,2,3,4,5]
	game.unlocked=5
	game.expedition={"version":2,"route":"shelf","routes":["shelf"],
		"facts":{"shelf":"Recovered branch","confluence_route":"concealed"},"completed":[6,8,10,11],
		"notes":{},"references":{},"entitlements":[],"history":[],"selected_thread":"shelf"}
	game._start_mission(11)
	# Fixture: a committed Confluence recovery, to isolate its actual result controls.
	game.sim.mission.recovered=true
	game.sim.mission.chosen_route="concealed"
	game.sim.mission.expedition_facts["confluence_packet"]="Recovered dispatch"
	game.screen="debrief"
	check(Confluence.present(game),"Confluence builds its recovery overlay")
	await settle()
	var result:=Api.state(game)
	check(result.text.any(func(t):return t=="CONCEALED RECOVERY"),"state reads the visible Confluence heading")
	var prompts:Array=result.prompts
	check(prompts.size()==1 and prompts[0].kind=="confluence_recovery","the visible recovery scene owns the result prompt")
	var labels:Array=prompts[0].buttons.map(func(b):return b.label) if not prompts.is_empty() else []
	check(labels==["CONTINUE","CONTINUE","RETRY","ARCHIVE"],
		"the recovery prompt gives the same actions as the scene: "+str(labels))
	var next=await Api.order(game,{"order":"answer","button":"CONTINUE","index":0})
	check(next.ok and game.screen=="briefing" and game.get_meta("onboard2_fit_index",-1)==12,
		"answer presses the actual continuation into Concealed Record: "+str(next))

	game._start_mission(12)
	game.sim.paused=true
	game.ocean.fit_chart()
	game._refresh()
	await settle()
	var before:=Api.state(game)
	check(not before.chart.has("work_sites") and not JSON.stringify(before.controls).contains("WITNESS ACCOUNT"),
		"the adapter knows neither the account nor its work sites before the witness is acquired")
	# Fixture: the landed witness makes the real account and chart marks available.
	game.sim.mission.witness_evacuation.state="landed"
	Concealed.reveal(game.sim)
	game._refresh()
	await settle()
	var learned:=Api.state(game)
	var marks:Array=learned.chart.get("work_sites",[])
	check(marks.map(func(site):return site.name)==["COLLAPSED BUNKER SCREEN","CLEAR SERVICE MOUTH","SHELTERED LOWER MOUTH"],
		"the earned chart names the screen and both cradles")
	var account=await Api.order(game,{"order":"control","label":"WITNESS ACCOUNT"})
	var open:Array=Api.state(game).prompts.filter(func(p):return p.kind=="witness_account")
	check(account.ok and open.size()==1 and open[0].text.contains("SONAR OPERATOR") and open[0].text.contains("longer lower turn"),
		"the real witness sheet stays open and provides its account and placement tradeoff: "+str([account,open]))
	var tow={"order":"control","object":"COLLAPSED BUNKER SCREEN","label":"ATTACH TOW"}
	var blocked=await Api.order(game,tow.merged({"craft":"DRONE A"}))
	check(not blocked.ok and game.mission_hud.page=="inspect" and game.sim.selected==0
		and game.sim.concealed_status().phase=="ready","a named tow cannot retarget through the witness sheet")
	var unrelated=await Api.order(game,{"order":"control","label":"TOOLS","craft":"DRONE A"})
	check(not unrelated.ok and game.mission_hud.page=="inspect" and game.sim.selected==0,
		"an unrelated named control cannot close the witness sheet or change the selected craft")
	var local=await Api.order(game,{"order":"answer","button":"LOCAL ORDERS"})
	check(local.ok and game.mission_hud.page=="object","answer presses the exposed LOCAL ORDERS button: "+str(local))
	await Api.order(game,{"order":"answer","button":"BACK"})
	var distant=await Api.order(game,tow)
	check(not distant.ok and str(distant.refusal).contains("greyed out") and game.sim.concealed_status().phase=="ready",
		"the real local button refuses to attach at a distance")
	game.sim.units[0].pos=game.sim.concealed_status().pos-Vector2(0,30)
	game.sim.units[0].vel=Vector2.ZERO
	game._refresh()
	await settle()
	var nearby=await Api.order(game,tow)
	check(nearby.ok and game.sim.concealed_status().phase=="towing","the real local button attaches the ready physical tow")
	game.queue_free()
	await settle()
# Every number the player's contact list may hold: only Sirens it has received appear in state.
func no_hidden_sirens(game,s:Dictionary,label:String):
	var text:=JSON.stringify(s)
	check(not s.has("truth") and not text.contains("TESTING ONLY"),label+": no truth block without the flag")
	var received:Array=s.contacts.map(func(c):return int(c.id))
	for id in received:check(game.sim.contacts.has(id),label+": a listed contact is a received contact")
	for i in game.sim.sirens.size():
		if i in received:continue
		var p:Vector2=game.sim.sirens[i].pos
		check(not text.contains("[%s,%s]"%[snappedf(p.x,0.1),snappedf(p.y,0.1)]),label+": an unreceived Siren's position is not in state")
		check(not text.contains("\"S%d "%(i+1)) and not text.contains("S%d PATROLLER"%(i+1)),label+": an unreceived Siren is not named")
# Answers a tip card the way a player would (GOT IT), whatever is open.
var emps_used:=0
func answer_tips(game,state:Dictionary)->Dictionary:
	for p in state.prompts:
		if p.kind=="tip":
			var r=await Api.order(game,{"order":"answer","button":"GOT IT"})
			check(r.ok,"GOT IT answers an open tip card")
			state=Api.state(game)
	# A tester plays what it reads: a lock warning on Quietus is answered with an EMP pulse (the player's own tool), then the dive goes on.
	if not state.locks.is_empty() and state.tools.left.get("emp",0)>0:
		var r=await Api.order(game,{"order":"tool","tool":"emp","craft":"QUIETUS"})
		if r.ok:emps_used+=1
		state=Api.state(game)
	return state
func run():
	var game=await make()
	# --- the title and the menus: text and buttons, no pixels ---
	var s0:=Api.state(game)
	check(s0.screen=="menu" and s0.has("text") and s0.prompts.size()==1,"before a dive the state names the screen and its buttons")
	check(s0.prompts[0].buttons.size()>0,"the title offers buttons by label")
	var refused=await Api.order(game,{"order":"route","points":[[300,300]]})
	check(not refused.ok and str(refused.refusal).contains("No dive"),"a dive order with no dive running is refused in words")
	var locked=await Api.order(game,{"order":"start","operation":3})
	check(not locked.ok and str(locked.refusal).contains("locked"),"an operation that is not unlocked cannot be started")
	# --- start operation 01 as the screens do ---
	var started=await Api.order(game,{"order":"start","operation":1})
	check(started.ok and game.screen=="mission" and game.sim.paused,"start opens operation 01 paused, as ENTER WATER does")
	var s1:=Api.state(game)
	check(s1.screen=="mission" and s1.operation.number==1 and s1.time.state=="paused","state: mission screen, operation 01, paused")
	check(s1.crafts.size()==3 and s1.crafts[0].name=="QUIETUS" and s1.crafts[1].aboard and s1.crafts[2].aboard,"state: three craft, the drones aboard")
	check(s1.has("oxygen") and s1.has("hull") and s1.oxygen.seconds_left>0 and s1.has("extraction") and s1.has("tools") and s1.has("hunt") and s1.has("strip"),"state carries oxygen, hull, extraction, tools, Hunt and the strip")
	check(s1.objectives.size()==1 and s1.objectives[0].has("search_radius") and s1.objectives[0].label.begins_with("UNKNOWN"),"state: the objective is a search area with its radius, named as the chart names it")
	check(s1.contacts.is_empty() and game.sim.sirens.size()>0,"no Siren is listed before any is received")
	no_hidden_sirens(game,s1,"at start")
	# truth is an opt-in for debug builds, clearly marked
	var truth:=Api.state(game,{"truth":true})
	if OS.is_debug_build():
		check(truth.has("truth") and str(truth.truth.WARNING).contains("TESTING ONLY") and truth.truth.sirens.size()==game.sim.sirens.size(),"truth:true in a debug build adds the marked real Siren list")
	else:
		check(not truth.has("truth") and truth.has("truth_refused"),"truth:true in a release build is refused")
	# --- orders refuse in the game's own words ---
	var early_photo=await Api.order(game,{"order":"photo"})
	check(not early_photo.ok and str(early_photo.refusal).contains("Search the dashed area"),"photo with no subject in reach is refused with the camera's own words")
	var depth_same=await Api.order(game,{"order":"depth","band":"middle"})
	check(not depth_same.ok and str(depth_same.refusal).contains("adjacent band"),"depth to the band it is already in is refused in the game's words (one band at a time, no instant dive)")
	var bad_craft=await Api.order(game,{"order":"route","craft":"NOBODY","points":[[300,300]]})
	check(not bad_craft.ok,"an unknown craft is refused")
	# --- WP-136: the chart, route_check, a drone still aboard, the flash report (the torpedo target is in play_api_modes_tests) ---
	check(s1.has("chart") and s1.chart.kind in ["opening","earned"],"state carries the chart the player can see")
	if s1.chart.kind=="opening":
		check(s1.chart.rock is Array and not s1.chart.rock.is_empty() and s1.chart.rock[0] is Array and s1.chart.rock[0][0].size()==2,"opening chart lists the briefed rock as polygons in chart metres")
	var q0:Vector2=game.sim.units[0].pos
	var rock_edge:Array=s1.chart.rock[0][0] if s1.chart.kind=="opening" else [q0.x,q0.y]
	var legs_before:int=game.sim.route_goals(0).size()
	var rc=await Api.order(game,{"order":"route_check","craft":"QUIETUS","points":[[q0.x+30,q0.y],[rock_edge[0],rock_edge[1]]]})
	check(rc.ok and rc.legs.size()==2 and rc.has("crosses_charted_rock") and rc.legs[0].has("crosses_charted_rock"),"route_check answers per leg whether it crosses charted rock")
	check(game.sim.route_goals(0).size()==legs_before and game.sim.units[0].pos==q0,"route_check plots nothing and moves nothing")
	var clear_leg=await Api.order(game,{"order":"route_check","points":[[q0.x+20,q0.y]]})
	check(clear_leg.ok and not clear_leg.crosses_charted_rock,"a short leg in open water reads clear")
	var aboard_route=await Api.order(game,{"order":"route","craft":"DRONE A","points":[[q0.x+60,q0.y]]})
	check(not aboard_route.ok and str(aboard_route.refusal).contains("deploy it first") and game.sim.DroneBay.aboard(game.sim.units[1]),"a route for a drone still aboard is refused and does not launch it")
	# WP-162: with drone A in the water and selected, `deploy` launches drone B (still aboard) instead of refusing.
	var dep_a=await Api.order(game,{"order":"deploy","craft":"DRONE A"})
	var dep_b=await Api.order(game,{"order":"deploy"})
	check(dep_a.ok and dep_b.ok and not game.sim.DroneBay.aboard(game.sim.units[2]),"deploy with drone A out and selected launches drone B instead of refusing")
	var flash_try=await Api.order(game,{"order":"photo","flash":true})
	check(flash_try.has("flash") and flash_try.flash.has("fired") and flash_try.flash.fitted==false and flash_try.flash.fired==false and str(flash_try.flash.get("why_not","")).contains("No flash unit"),"photo with flash:true reports that no flash fired and why")
	# an order is no teleport: it plots a route and the craft stays where it is until time runs
	var start_pos:Vector2=game.sim.units[0].pos
	var plotted=await Api.order(game,{"order":"route","craft":"QUIETUS","points":[[400,760],[800,640],[1100,560],[1200,470]]})
	check(plotted.ok and plotted.points_accepted==4 and game.sim.units[0].pos==start_pos,"route plots four legs and moves nothing by itself")
	check(Api.state(game).crafts[0].route.size()==4,"state shows the craft's four route points")
	check(not game.sim.queue_mode,"the route order puts the TAPS toggle back as it found it")
	# run: the dive runs at speed 4, stops at anything that needs an answer
	# WP-170: a speed a release player cannot choose is refused, never reaching the debug console (which marks the profile DEV).
	var odd=await Api.order(game,{"order":"speed","speed":3.0})
	check(not odd.ok and not odd.has("marked_dev") and is_equal_approx(game.time_speed,1.0),"speed 3 is refused with a plain refusal and no DEV mark: "+str(odd.get("refusal","")))
	var out:=Api.run(game,{"seconds":10.0,"speed":4.0})
	check(out.ok and out.has("state") and out.has("events") and out.has("messages") and out.game_seconds>0.0,"run returns the state, events and messages")
	check(game.sim.paused and out.state.time.state=="paused","run leaves the dive paused so nothing runs between commands")
	var rate:float=out.game_seconds_per_real_second
	print("PLAY API run rate: ",rate," game seconds per real second (first run, speed 4)")
	check(out.game_seconds>=9.9 or out.stopped!="time_elapsed","run covers the asked game seconds or says why it stopped")
	# --- drive to the objective with commands only ---
	var s:Dictionary=out.state
	var guard_runs:=0
	while guard_runs<12 and s.screen=="mission" and not (s.crafts[0].route.is_empty() and s.crafts[0].speed<1.0):
		guard_runs+=1
		s=await answer_tips(game,s)
		out=Api.run(game,{"seconds":10.0,"speed":4.0,"insist":true}) # WP-173: an open lock card is run through on purpose
		s=out.state
		no_hidden_sirens(game,s,"run %d"%guard_runs)
		if out.stopped in ["dive_ended","craft_lost"]:break
	check(s.screen=="mission" and s.outcome=="","Quietus reached the search area alive")
	check(s.camera.ready,"in reach the camera context is ready (state.camera.ready)")
	var near:bool=game.sim.units[0].pos.distance_to(game.sim.mission.objectives[0].pos)<260.0
	check(near,"Quietus is within camera reach of the spire")
	# --- photograph it ---
	var shot=await Api.order(game,{"order":"photo","insist":true})
	check(shot.ok,"photo starts an exposure: "+str(shot.get("refusal","")))
	var exposure:=Api.state(game)
	check(exposure.crafts[0].has("exposure"),"state shows the exposure under way")
	var tries:=0
	while tries<10 and not Api.state(game).objectives[0].status=="FILED":
		tries+=1
		var look:Dictionary=await answer_tips(game,Api.state(game))
		if not look.crafts[0].has("exposure"):await Api.order(game,{"order":"photo","insist":true}) # an exposure a lock interrupted is taken again
		out=Api.run(game,{"seconds":6.0,"speed":2.0,"insist":true})
		if out.stopped in ["dive_ended","craft_lost"]:break
	var filed:=Api.state(game)
	check(filed.objectives[0].status=="FILED","the objective reads FILED once the frame is secured")
	check(filed.objectives[0].has("photo_grade") and filed.objectives[0].photo_grade in ["A","B","C"],"state carries the filed photo's grade")
	# WP-150: the reported percent is the filed record's quality (what the dive message and result show), not the best single frame.
	check(filed.objectives[0].has("photo_percent") and filed.objectives[0].photo_percent==roundi(float(game.sim.mission.objectives[0].photo_quality)*100.),"state photo percent is the filed record quality")
	check(filed.extraction.records_complete,"state: the records are complete, Quietus may head for extraction")
	# --- route home, run until the result screen ---
	var home=await Api.order(game,{"order":"route","craft":"QUIETUS","points":[[1100,560],[800,640],[400,760],[140,800]]})
	check(home.ok,"route home is accepted")
	guard_runs=0
	s=filed
	while guard_runs<16 and s.screen=="mission":
		guard_runs+=1
		s=await answer_tips(game,s)
		out=Api.run(game,{"seconds":10.0,"speed":4.0,"insist":true}) # WP-173: an open lock card is run through on purpose
		s=out.state
		if out.stopped=="craft_lost":break
	check(s.screen=="debrief" and game.sim.outcome=="won","the dive ends recovered: the state names the result screen")
	check(game.completed.has(0) and s.text.any(func(t):return str(t).contains("ARCHIVE RECOVERED")),"the result screen says ARCHIVE RECOVERED and operation 01 is recovered")
	check(s.prompts.size()==1 and s.prompts[0].buttons.size()>0,"the result screen lists its buttons")
	var after=await Api.order(game,{"order":"route","points":[[300,300]]})
	check(not after.ok,"no dive order works on the result screen")
	# --- the hub is reachable through its button's label too ---
	var labels:Array=s.prompts[0].buttons.map(func(b):return b.label)
	var back_label:String=""
	for l in labels:
		if str(l).to_upper().contains("OPERATIONS"):back_label=l
	if not back_label.is_empty():
		var back=await Api.order(game,{"order":"answer","button":back_label})
		check(back.ok,"answer presses a screen button by its label")
	check(game.get_node_or_null("Frontend")==null,"no pixel tap and no title overlay were needed")
	game.queue_free();await settle()
	# --- WP-175: the order wheel's pages and buttons, by label (op 15 Needle Strait's RELEASE VANE is on the REACH WORK page) ---
	var wheel_game=await make()
	wheel_game.unlocked=20
	var w_start=await Api.order(wheel_game,{"order":"start","operation":16})
	check(w_start.ok and int(wheel_game.sim.mission.id)==15,"WP-175: operation 16 starts the Needle Strait dive (catalog id 15)")
	var w0:=Api.state(wheel_game)
	check(w0.has("controls") and w0.controls[0].page=="craft" and w0.controls[0].controls.any(func(c):return str(c.label).contains("TOOLS")),"WP-175: state lists the wheel's root page with its buttons")
	var w_none=await Api.order(wheel_game,{"order":"control","label":"NO SUCH BUTTON"})
	check(not w_none.ok and w_none.has("available") and w_none.available.size()>0,"WP-175: control with no matching label is refused and lists the available labels")
	var w_far=await Api.order(wheel_game,{"order":"control","label":"RELEASE VANE"})
	check(not w_far.ok and str(w_far.refusal).contains("greyed out") and str(w_far.refusal).contains("away") and not wheel_game.advanced_orders,"WP-175: away from the vane site RELEASE VANE is refused with its own reason: "+str(w_far.get("refusal","")))
	wheel_game.sim.units[0].pos=Vector2(800,2380) # test only: stand at the vane site (a player sails there)
	for n in 3:await process_frame
	var w_site:=Api.state(wheel_game)
	var glass_rows:Array=w_site.controls.filter(func(p):return p.page=="glass")
	check(glass_rows.size()==1 and glass_rows[0].controls.any(func(c):return str(c.label).contains("RELEASE VANE")),"WP-175: at the vane site state lists the REACH WORK page with RELEASE VANE")
	var w_vane=await Api.order(wheel_game,{"order":"control","label":"release vane"})
	check(w_vane.ok and w_vane.pressed=="RELEASE VANE" and w_vane.page=="REACH WORK" and not wheel_game.sim.mission.glass_reach.job.is_empty(),"WP-175: RELEASE VANE at the site is pressed through the REACH WORK page and the job starts: "+JSON.stringify(w_vane))
	check(not wheel_game.advanced_orders,"WP-175: the wheel is closed again after the order")
	wheel_game.queue_free();await settle()
	# --- WP-179: buttons on an OBJECT's wheel (op 11 Warning Chain: the west service inlet's START BACKUP), by label and by object ---
	var chain_game=await make()
	chain_game.unlocked=20
	check((await Api.order(chain_game,{"order":"start","operation":11})).ok and int(chain_game.sim.mission.id)==10,"WP-179: operation 11 starts the Warning Chain dive (catalog id 10)")
	chain_game.sim.units[0].pos=Vector2(485,1004) # test only: stand at the inlet (a player sails there)
	chain_game.sim.units[0].band=1
	var c_ran=await Api.run(chain_game,{"seconds":6.0,"speed":4})
	for n in 3:await process_frame
	var c_state:=Api.state(chain_game)
	var inlet_rows:Array=c_state.get("object_controls",[]).filter(func(o):return str(o.object).contains("INLET"))
	check(inlet_rows.size()==1 and inlet_rows[0].controls.any(func(c):return str(c.label).contains("START BACKUP")),"WP-179: state.object_controls lists the inlet's START BACKUP under its name: "+JSON.stringify(c_state.get("object_controls",[])).substr(0,300))
	var c_press=await Api.order(chain_game,{"order":"control","object":"inlet","label":"start backup"})
	check(c_press.ok and str(c_press.pressed).begins_with("START BACKUP") and str(c_press.object).contains("INLET") and not chain_game.advanced_orders,"WP-179: control with object presses the inlet's START BACKUP and closes the wheel: "+JSON.stringify(c_press).substr(0,300))
	chain_game.queue_free();await settle()
	await recall_results()
	await campaign_work_controls()
	print("PLAY API CHECKS ",checks," FAILURES ",failures);quit(1 if failures else 0)
