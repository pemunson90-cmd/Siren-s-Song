extends SceneTree
var checks=0
var failures=0
func check(ok,label):
 checks+=1
 if not ok:failures+=1;printerr("FAIL ",label)
func _initialize():call_deferred("run")
func run():
 var game=load("res://scenes/main.tscn").instantiate();game.store.path="user://recon-grade-main.save"
 for suffix in ["",".bak",".tmp"]:DirAccess.remove_absolute(game.store.path+suffix)
 root.add_child(game);game.set_process(false)
 # Mechanical local photograph fixture. Quietus remains at extraction while
 # its physically present drone performs the ordinary exposure and recovery.
 game._start_mission(0);preload("res://tests/fixtures/player_dive.gd").launch_drones(game.sim);game.sim.units[1].pos=game.sim.mission.objectives[0].pos
 game.sim.command("select",{"unit":1});check(game.sim.command("camera"),"real close drone exposure begins")
 game.sim.paused=false
 for n in 250:game.sim.advance(1./60)
 game._process(0.)
 check(game.screen=="debrief" and game.sim.outcome=="won","actual remote photograph completes current operation")
 var text="\n".join(game.panel_box.find_children("*","Label",true,false).map(func(label):return label.text))
 check(text.contains("INTEL PHOTO GRADE"),"operation debrief displays earned proximity/craft grade")
 var saved=game.store.load_game()
 check(not saved.is_empty() and saved.photo_records["0:0"].photo_quality>.5,"current save preserves actual photo even without gallery plate")
 game.photo_records={};game._load_archive()
 check(game.photo_records["0:0"].photo_quality>.5,"campaign photo grade restores through real Main loader")
 var key:String=game.sim.mission.objectives[0].optical
 var best:float=game.recovered_evidence[key].photo_quality
 game._start_mission(0)
 var objective=game.sim.mission.objectives[0]
 game.sim.units[1].pos=objective.pos+Vector2.from_angle(2.74)*155
 game.sim.units[1].angle=2.74+PI
 game.sim.command("select",{"unit":1});game.sim.command("camera")
 game.sim.paused=false
 for n in 480:game.sim.advance(1./60)
 game._process(0.)
 check(game.screen=="debrief" and objective.photo_quality<best,"replay returns a weaker usable record")
 game._load_archive()
 check(is_equal_approx(game.recovered_evidence[key].photo_quality,best),"saved field record preserves the better dive's grade")
 game._new_campaign();check(game.photo_records.is_empty(),"new campaign clears previous photo score")
 game.queue_free();await process_frame
 for suffix in ["",".bak",".tmp"]:DirAccess.remove_absolute("user://recon-grade-main.save"+suffix)
 print("RECON GRADE MAIN CHECKS ",checks," FAILURES ",failures);quit(1 if failures else 0)
