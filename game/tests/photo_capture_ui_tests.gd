extends SceneTree
# PHOTO1 through the real Main: viewfinder state, archive viewer, intel and saves.
const PhotoPay=preload("res://src/presentation/photo_pay/photo_pay.gd")
var checks=0
var failures=0
func check(ok,label):
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",label)
func _initialize():call_deferred("run")
func run_sim(s,seconds):
	s.paused=false
	for n in ceili(seconds*60):s.advance(1./60)
	s.paused=true
func run():
	var game=load("res://scenes/main.tscn").instantiate();game.store.path="user://photo-ui-%d-%d.save"%[OS.get_process_id(),Time.get_ticks_usec()]
	root.add_child(game);game.set_process(false)
	game._start_mission(0);var s=game.sim;s.sirens=[]
	var spire=Vector2(1300,300);var facing=2.74
	s.units[0].pos=spire+Vector2.from_angle(facing)*110;s.units[0].angle=facing+PI
	run_sim(s,0.2) # Let the actual forward-camera discovery pulse acquire the subject.
	game.ocean.sim=s;game._refresh();game.ocean._process(0.0)
	check(game.ocean.optical_feed.visible,"viewfinder opens when a subject is in reach, before any exposure")
	check(game.order_buttons.camera.text=="PHOTO","camera control is labelled PHOTO for an optical subject")
	s.command("camera");run_sim(s,5)
	s.units[0].pos=spire+Vector2.from_angle(facing+PI)*110;s.units[0].angle=facing
	s.command("camera");run_sim(s,5)
	s.outcome="won" # WP-34: frames are retained when the dive ends, not while it runs
	game._retain_evidence()
	var entry=game.recovered_evidence.get("spire",{})
	check(entry.get("shots",[]).size()==2,"two frames of one subject are retained in the archive")
	game._evidence_gallery(0,-1,true)
	var plates=game.panel_box.find_children("*","Control",true,false).filter(func(c):return c.get("vm") is Dictionary and not c.vm.is_empty())
	check(plates.size()==2,"compare mode shows two stored frames drawn from frame data")
	game._intel_screen()
	var text="\n".join(game.panel_box.find_children("*","Label",true,false).map(func(label):return label.text))
	check(text.contains("PHOTOGRAPHIC INTELLIGENCE") and text.contains("CAMERA RESEARCH"),"intel and research screen builds")
	# Film that comes home becomes intel and survives the save.
	s.outcome="won";s.mission["recovered"]=true
	game._debrief()
	check(game.photo_intel.has("spire_wreck") and game.photo_intel.has("spire_scoring"),"recovered film becomes persistent intel")
	check(game.store.load_game().get("intel",{}).has("spire_wreck"),"intel is written to the archive")
	game.photo_intel={};game.recovered_evidence={};game._load_archive()
	check(game.photo_intel.has("spire_wreck") and game.recovered_evidence.get("spire",{}).get("shots",[]).size()==2,"intel and stored frames restore through the real loader")
	game._new_campaign();check(game.photo_intel.is_empty(),"new campaign clears intel")
	game.queue_free();await process_frame
	photo_pay_case()
	print("PHOTO CAPTURE UI CHECKS ",checks," FAILURES ",failures);quit(1 if failures else 0)

func photo_pay_case():
	var record={"name":"Recovered subject","captured":true,"photo_quality":0.8,"subject":{"size":70.0}}
	var mission={"id":17,"objectives":[record],"photo":{"shots":[{"obj":0,"usable":true,"intel":{"silt_scour":0.8}}]}}
	var text=PhotoPay.debrief_text(mission,{"silt_scour":{"q":0.3,"op":17}})
	check("opens and marks a passage in Last Boat Out" in text and "marks no chart" not in text,"qualifying recovered Silt Scour reports its chart and passage benefit")
	text=PhotoPay.debrief_text(mission,{"silt_scour":{"q":0.29,"op":17}})
	var without_archive=PhotoPay.debrief_text(mission,{})
	check("needs more detail in the recovered archive" in text and "needs more detail in the recovered archive" in without_archive and "Last Boat Out" not in text and "Last Boat Out" not in without_archive and "marks no chart" not in text,"only the recovered archive can qualify Silt Scour for its chart effect")
	mission.id=16
	mission.photo.shots[0].intel={"exhaust_stack":0.35}
	text=PhotoPay.debrief_text(mission,{"exhaust_stack":{"q":0.35,"op":16}})
	check("marks a lane that muffles sound in Last Shift" in text and "CAMERA RESEARCH · THERMAL IMAGER cut" in text,"qualified Exhaust Stack reports the acoustic lane and camera research together")
	mission.id=0
	mission.photo.shots[0].intel={"spire_wreck":0.5}
	text=PhotoPay.debrief_text(mission,{"spire_wreck":{"q":0.5,"op":0}})
	check("kept in the archive; it opens no camera research and marks no chart" in text and "LATER CHARTS" not in text,"a feature with no later chart or research still has the archive-only description")
